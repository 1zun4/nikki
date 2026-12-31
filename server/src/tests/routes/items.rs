use std::sync::Arc;

use data_encoding::BASE64URL_NOPAD;
use serde_json::{Value, json};
use tokio::join;
use tokio::task::JoinSet;

use crate::config::Limits;
use crate::tests::{Answer, Server};

/// @agent claude-opus-5-6
fn item(id: u8, replaces: Option<u64>, bytes: usize) -> Value {
    json!({
        "id": BASE64URL_NOPAD.encode(&[id; 32]),
        "replaces": replaces,
        "data": BASE64URL_NOPAD.encode(&vec![id; bytes]),
    })
}

/// @agent claude-opus-5-6
async fn store(server: &Server, token: &str, items: &[Value]) -> Answer {
    server.bearer(token, "POST /items", &json!(items)).await
}

/// @agent claude-opus-5-6
async fn fetch(server: &Server, token: &str, after: u64) -> (Vec<(Value, Value)>, Value) {
    let answer = server
        .bearer(token, &format!("GET /items?after={after}"), &Value::Null)
        .await;
    let items = answer.body["items"]
        .as_array()
        .unwrap()
        .iter()
        .map(|item| (item["id"].clone(), item["number"].clone()))
        .collect();
    (items, answer.body["lastNumber"].clone())
}

/// @agent claude-opus-5-6
fn listed(items: &[(u8, u64)], last: u64) -> (Vec<(Value, Value)>, Value) {
    let items = items
        .iter()
        .map(|(id, number)| (json!(BASE64URL_NOPAD.encode(&[*id; 32])), json!(number)))
        .collect();
    (items, json!(last))
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn items_are_numbered_and_fetched_by_number() {
    let server = Server::new().await;
    let (_, token) = server.account().await;
    let (_, neighbour) = server.account().await;

    assert_eq!(fetch(&server, &token, 0).await, listed(&[], 0));
    let answer = store(&server, &token, &[item(1, None, 5), item(2, None, 0)]).await;
    assert_eq!(answer.body, json!({ "lastNumber": 2 }));
    let answer = store(&server, &token, &[item(1, Some(1), 7)]).await;
    assert_eq!(answer.body, json!({ "lastNumber": 3 }));

    assert_eq!(
        fetch(&server, &token, 0).await,
        listed(&[(2, 2), (1, 3)], 3)
    );
    assert_eq!(fetch(&server, &token, 2).await, listed(&[(1, 3)], 3));
    assert_eq!(fetch(&server, &token, 3).await, listed(&[], 3));
    assert_eq!(fetch(&server, &neighbour, 0).await, listed(&[], 0));

    let answer = server
        .bearer(&token, "GET /items?after=2", &Value::Null)
        .await;
    assert_eq!(
        answer.body["items"][0]["data"],
        BASE64URL_NOPAD.encode(&[1; 7])
    );
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn an_upload_that_does_not_know_the_newest_number_changes_nothing() {
    let server = Server::new().await;
    let (_, token) = server.account().await;
    store(&server, &token, &[item(1, None, 1)]).await;
    store(&server, &token, &[item(1, Some(1), 1)]).await;

    for items in [
        vec![item(2, None, 1), item(1, None, 1)],
        vec![item(2, None, 1), item(1, Some(1), 1)],
        vec![item(2, Some(1), 1)],
        vec![item(2, None, 1), item(2, None, 1)],
    ] {
        let answer = store(&server, &token, &items).await;
        assert_eq!(answer.code(), (409, "outdated"));
    }
    assert_eq!(fetch(&server, &token, 0).await, listed(&[(1, 2)], 2));
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn uploads_at_the_same_time_get_numbers_of_their_own() {
    let server = Arc::new(Server::new().await);
    let (_, token) = server.account().await;
    let mut uploads = JoinSet::new();
    for id in 0..16 {
        let (server, token) = (server.clone(), token.clone());
        uploads.spawn(async move {
            let items = [item(id, None, 1), item(id + 100, None, 1)];
            store(&server, &token, &items).await.code().0
        });
    }

    assert_eq!(uploads.join_all().await, [200; 16]);

    let (items, last) = fetch(&server, &token, 0).await;
    let numbers: Vec<_> = items.into_iter().map(|(_, number)| number).collect();
    assert_eq!(numbers, (1..=32).map(Value::from).collect::<Vec<_>>());
    assert_eq!(last, 32);
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn only_one_of_two_uploads_replaces_an_item() {
    let server = Server::new().await;
    let (_, token) = server.account().await;
    store(&server, &token, &[item(1, None, 1)]).await;
    let (one, two) = ([item(1, Some(1), 2)], [item(1, Some(1), 3)]);

    let (first, second) = join!(store(&server, &token, &one), store(&server, &token, &two));

    let mut answers = [first.code().0, second.code().0];
    answers.sort();
    assert_eq!(answers, [200, 409]);
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn an_account_holds_a_limited_number_of_items_and_bytes() {
    let server = Server::with(|config| {
        config.limits = Limits {
            item_bytes: 100,
            account_items: 2,
            account_bytes: 150,
            ..Limits::default()
        };
    })
    .await;
    let (_, token) = server.account().await;
    let full = (507, "account_full");

    let answer = store(&server, &token, &[item(1, None, 101)]).await;
    assert_eq!(answer.code(), (413, "too_large"));

    assert_eq!(
        store(&server, &token, &[item(1, None, 100)]).await.status,
        200
    );
    let answer = store(&server, &token, &[item(2, None, 51)]).await;
    assert_eq!(answer.code(), full);
    assert_eq!(
        store(&server, &token, &[item(2, None, 50)]).await.status,
        200
    );
    let answer = store(&server, &token, &[item(3, None, 0)]).await;
    assert_eq!(answer.code(), full);

    let answer = store(&server, &token, &[item(1, Some(1), 10)]).await;
    assert_eq!(answer.status, 200);
    let answer = store(&server, &token, &[item(2, Some(2), 100)]).await;
    assert_eq!(answer.status, 200);
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn a_page_is_no_larger_than_a_request_may_be() {
    let server = Server::with(|config| config.limits.request_bytes = 1000).await;
    let (_, token) = server.account().await;
    for id in 0..5 {
        let answer = store(&server, &token, &[item(id, None, 400)]).await;
        assert_eq!(answer.status, 200);
    }

    let pages = [(0, vec![1, 2, 3]), (3, vec![4, 5]), (5, vec![])];

    for (after, numbers) in pages {
        let (items, last) = fetch(&server, &token, after).await;
        let found: Vec<_> = items.into_iter().map(|(_, number)| number).collect();
        assert_eq!(found, numbers);
        assert_eq!(last, 5);
    }
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn an_id_has_32_bytes() {
    let server = Server::new().await;
    let (_, token) = server.account().await;
    let answer = store(&server, &token, &[json!({ "id": "AAAA", "data": "" })]).await;
    assert_eq!(answer.code(), (400, "invalid_request"));
}
