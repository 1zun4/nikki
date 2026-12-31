use std::num::{NonZeroU32, NonZeroU64, NonZeroUsize};
use std::sync::Arc;
use std::time::{Duration, Instant};

use axum::body::Body;
use axum::http::Method;
use axum::http::header::{CONTENT_LENGTH, RETRY_AFTER};
use data_encoding::BASE64URL_NOPAD;
use serde_json::{Value, json};
use tokio::join;
use tokio::task::JoinSet;

use crate::config::Limits;
use crate::state::MAX_UPLOADS;
use crate::tests::{Answer, Server, request};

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
/// @agent gemini-4-neon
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
    ] {
        let answer = store(&server, &token, &items).await;
        assert_eq!(answer.code(), (409, "outdated"));
    }
    assert_eq!(fetch(&server, &token, 0).await, listed(&[(1, 2)], 2));
}

/// @agent gemini-4-neon
#[tokio::test]
async fn duplicate_ids_and_too_many_items_are_refused() {
    let server = Server::new().await;
    let (_, token) = server.account().await;

    for items in [
        vec![item(2, None, 1), item(2, None, 1)],
        vec![item(2, None, 1), item(2, Some(1), 1)],
    ] {
        let answer = store(&server, &token, &items).await;
        assert_eq!(answer.code(), (400, "duplicate_item"));
    }

    let many: Vec<Value> = (0..1001u32)
        .map(|i| {
            let mut id = [0u8; 32];
            id[..4].copy_from_slice(&i.to_be_bytes());
            json!({
                "id": BASE64URL_NOPAD.encode(&id),
                "replaces": null,
                "data": "",
            })
        })
        .collect();
    let answer = store(&server, &token, &many).await;
    assert_eq!(answer.code(), (400, "too_many_items"));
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

/// @agent gemini-4-neon
#[tokio::test]
async fn list_never_shows_an_item_above_last_number_under_concurrent_writes() {
    let server = Arc::new(Server::new().await);
    let (_, token) = server.account().await;
    let mut tasks = JoinSet::new();
    for worker in 0..20u8 {
        let (server, token) = (server.clone(), token.clone());
        tasks.spawn(async move {
            for step in 0..3u8 {
                let id = worker * 3 + step;
                assert_eq!(
                    store(&server, &token, &[item(id, None, 4)]).await.status,
                    200
                );
                let (items, last) = fetch(&server, &token, 0).await;
                let last = last.as_u64().unwrap();
                for (_, number) in items {
                    assert!(number.as_u64().unwrap() <= last);
                }
            }
        });
    }
    tasks.join_all().await;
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
/// @agent gemini-4-neon
#[tokio::test]
async fn an_account_holds_a_limited_number_of_items_and_bytes() {
    let server = Server::with(|config| {
        config.limits = Limits {
            item_bytes: NonZeroUsize::new(100).unwrap(),
            account_items: NonZeroU32::new(2).unwrap(),
            account_bytes: NonZeroU64::new(150).unwrap(),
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
/// @agent gemini-4-neon
#[tokio::test]
async fn a_page_is_no_larger_than_a_request_may_be() {
    let server = Server::with(|config| {
        config.limits.request_bytes = NonZeroUsize::new(1000).unwrap();
    })
    .await;
    let (_, token) = server.account().await;
    for id in 0..5 {
        let answer = store(&server, &token, &[item(id, None, 400)]).await;
        assert_eq!(answer.status, 200);
    }

    let pages = [(0, vec![1, 2]), (2, vec![3, 4]), (4, vec![5]), (5, vec![])];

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

/// @agent gemini-4-neon
#[tokio::test]
async fn uploads_are_limited_after_session_check() {
    let server = Server::new().await;
    let (_, token) = server.account().await;
    let held = server
        .state
        .uploads
        .acquire_many(MAX_UPLOADS as u32)
        .await
        .unwrap();

    let started = Instant::now();
    let unauthorized = store(&server, "invalid", &[]).await;
    assert_eq!(unauthorized.code(), (401, "unauthorized"));
    assert!(started.elapsed() < Duration::from_millis(500));

    let mut oversized = request(
        Method::POST,
        "/items",
        Some(format!("Bearer {token}")),
        Body::from("[]"),
    );
    oversized.headers_mut().insert(
        CONTENT_LENGTH,
        (server.state.config.limits.request_bytes.get() + 1)
            .to_string()
            .parse()
            .unwrap(),
    );
    let started = Instant::now();
    assert_eq!(server.send(oversized).await.code(), (413, "too_large"));
    assert!(started.elapsed() < Duration::from_millis(500));

    let busy = store(&server, &token, &[]).await;
    assert_eq!(busy.code(), (503, "server_busy"));
    assert_eq!(busy.headers[RETRY_AFTER], "1");

    drop(held);
    assert_eq!(store(&server, &token, &[]).await.status, 200);
}
