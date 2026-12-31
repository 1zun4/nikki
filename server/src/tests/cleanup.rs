use sea_orm::sea_query::Expr;
use sea_orm::{ActiveModelTrait, ColumnTrait, EntityTrait, IntoActiveModel, QueryFilter};
use serde_json::Value;
use time::Duration;

use crate::cleanup::run;
use crate::entities::account;
use crate::entities::session::{self, SessionKind};
use crate::http::now_utc;
use crate::tests::Server;

/// @agent claude-opus-5-6
#[tokio::test]
async fn an_account_restored_from_a_backup_is_deleted_again() {
    let server = Server::new().await;
    let (key, _) = server.account().await;
    let (_, neighbour) = server.account().await;
    let public_key = key.verifying_key().to_bytes().to_vec();
    let find = || {
        account::Entity::find()
            .filter(account::Column::PublicKey.eq(public_key.clone()))
            .one(&server.state.db)
    };
    let backup = find().await.unwrap().unwrap();
    server.signed(&key, "DELETE /account", &Value::Null).await;

    account::Entity::insert(backup.into_active_model().reset_all())
        .exec_without_returning(&server.state.db)
        .await
        .unwrap();
    assert!(find().await.unwrap().is_some());

    run(&server.state).await.unwrap();

    assert!(find().await.unwrap().is_none());
    let answer = server.bearer(&neighbour, "GET /items", &Value::Null).await;
    assert_eq!(answer.status, 200);
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
#[tokio::test]
async fn sessions_of_closed_browsers_are_removed() {
    let server = Server::new().await;
    let (key, _) = server.account().await;
    server.browser(&key).await;
    let account = account::Entity::find()
        .filter(account::Column::PublicKey.eq(key.verifying_key().to_bytes().to_vec()))
        .one(&server.state.db)
        .await
        .unwrap()
        .unwrap()
        .id;
    session::Entity::update_many()
        .col_expr(
            session::Column::LastUsedAt,
            Expr::value(now_utc() - Duration::hours(25)),
        )
        .filter(session::Column::AccountId.eq(account))
        .exec(&server.state.db)
        .await
        .unwrap();

    run(&server.state).await.unwrap();

    let left = session::Entity::find()
        .filter(session::Column::AccountId.eq(account))
        .all(&server.state.db)
        .await
        .unwrap();
    assert_eq!(left.len(), 1);
    assert_eq!(left[0].kind, SessionKind::Phone);
}
