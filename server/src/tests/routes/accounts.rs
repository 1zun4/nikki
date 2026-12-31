use std::fs::{create_dir, metadata, remove_file};
#[cfg(unix)]
use std::os::unix::fs::PermissionsExt;

use ed25519_dalek::SigningKey;
use rand::random;
use sea_orm::{ColumnTrait, EntityTrait, PaginatorTrait, QueryFilter};
use serde_json::{Value, json};
use tokio::join;
use uuid::Uuid;

use crate::config::SignUp;
use crate::entities::{account, item, session};
use crate::invitation;
use crate::tests::Server;

/// @agent claude-opus-5-6
async fn sign_up(server: &Server, key: &SigningKey, invitation: Option<&str>) -> (u16, String) {
    let answer = server
        .signed(
            key,
            "POST /accounts",
            &json!({ "name": "Phone", "invitation": invitation }),
        )
        .await;
    let (status, code) = answer.code();
    (status, code.to_owned())
}

/// @agent claude-opus-5-6
fn refused(status: u16, code: &str) -> (u16, String) {
    (status, code.to_owned())
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn a_closed_server_takes_nobody() {
    let server = Server::with(|config| config.sign_up = SignUp::Closed).await;
    let code = invitation::create(&server.state.db).await.unwrap();
    let key = SigningKey::from_bytes(&random());

    for invitation in [None, Some(code.as_str())] {
        assert_eq!(
            sign_up(&server, &key, invitation).await,
            refused(403, "sign_up_closed")
        );
    }
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn an_invitation_lets_one_person_in() {
    let server = Server::with(|config| config.sign_up = SignUp::Invite).await;
    let code = invitation::create(&server.state.db).await.unwrap();
    let typed = format!(" {} {}", code[..12].to_lowercase(), &code[12..]);
    let (first, second) = (
        SigningKey::from_bytes(&random()),
        SigningKey::from_bytes(&random()),
    );
    let needed = refused(403, "invitation_needed");

    assert_eq!(sign_up(&server, &first, None).await, needed);
    assert_eq!(sign_up(&server, &first, Some("WRONG")).await, needed);
    assert_eq!(sign_up(&server, &first, Some(&typed)).await.0, 201);
    assert_eq!(sign_up(&server, &second, Some(&code)).await, needed);
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn an_invitation_used_twice_at_once_lets_one_person_in() {
    let server = Server::with(|config| config.sign_up = SignUp::Invite).await;
    let code = invitation::create(&server.state.db).await.unwrap();
    let (first, second) = (
        SigningKey::from_bytes(&random()),
        SigningKey::from_bytes(&random()),
    );

    let (first, second) = join!(
        sign_up(&server, &first, Some(&code)),
        sign_up(&server, &second, Some(&code)),
    );

    let mut answers = [first.0, second.0];
    answers.sort();
    assert_eq!(answers, [201, 403]);
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn somebody_with_an_account_is_told_so_and_keeps_the_invitation() {
    let server = Server::with(|config| config.sign_up = SignUp::Invite).await;
    let [first, second] = [
        invitation::create(&server.state.db).await.unwrap(),
        invitation::create(&server.state.db).await.unwrap(),
    ];
    let key = SigningKey::from_bytes(&random());

    assert_eq!(sign_up(&server, &key, Some(&first)).await.0, 201);
    for invitation in [None, Some(first.as_str()), Some(second.as_str())] {
        assert_eq!(
            sign_up(&server, &key, invitation).await,
            refused(409, "account_exists")
        );
    }
    let stranger = SigningKey::from_bytes(&random());
    assert_eq!(sign_up(&server, &stranger, Some(&second)).await.0, 201);
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn a_deleted_account_leaves_nothing_behind() {
    let server = Server::new().await;
    let (key, token) = server.account().await;
    let browser = server.browser(&key).await;
    let (_, neighbour) = server.account().await;
    for token in [&token, &neighbour] {
        let stored = server
            .bearer(
                token,
                "POST /items",
                &json!([{ "id": "A".repeat(43), "data": "AAAA" }]),
            )
            .await;
        assert_eq!(stored.status, 200);
    }
    let id = account::Entity::find()
        .filter(account::Column::PublicKey.eq(key.verifying_key().to_bytes().to_vec()))
        .one(&server.state.db)
        .await
        .unwrap()
        .unwrap()
        .id;

    let answer = server.signed(&key, "DELETE /account", &Value::Null).await;

    assert_eq!(answer.status, 204);
    assert_eq!(rows(&server, id).await, [0, 0, 0]);
    assert_eq!(server.state.deleted_accounts.ids().await.unwrap(), [id]);
    #[cfg(unix)]
    assert_eq!(
        metadata(&server.state.config.deleted_accounts)
            .unwrap()
            .permissions()
            .mode()
            & 0o777,
        0o600
    );
    for token in [&token, &browser] {
        let answer = server.bearer(token, "GET /items", &Value::Null).await;
        assert_eq!(answer.code(), (401, "unauthorized"));
    }
    let again = server.signed(&key, "DELETE /account", &Value::Null).await;
    assert_eq!(again.code(), (404, "unknown_account"));
    let kept = server.bearer(&neighbour, "GET /items", &Value::Null).await;
    assert_eq!(kept.body["items"].as_array().unwrap().len(), 1);
}

/// @agent claude-opus-5-6
async fn rows(server: &Server, id: Uuid) -> [u64; 3] {
    let db = &server.state.db;
    [
        account::Entity::find_by_id(id).count(db).await.unwrap(),
        session::Entity::find()
            .filter(session::Column::AccountId.eq(id))
            .count(db)
            .await
            .unwrap(),
        item::Entity::find()
            .filter(item::Column::AccountId.eq(id))
            .count(db)
            .await
            .unwrap(),
    ]
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn an_account_stays_when_its_deletion_cannot_be_noted() {
    let server = Server::new().await;
    let (key, token) = server.account().await;
    let path = &server.state.config.deleted_accounts;
    remove_file(path).unwrap();
    create_dir(path).unwrap();

    let answer = server.signed(&key, "DELETE /account", &Value::Null).await;

    assert_eq!(answer.status, 500);
    let kept = server.bearer(&token, "GET /items", &Value::Null).await;
    assert_eq!(kept.status, 200);
}
