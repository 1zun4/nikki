use std::net::{IpAddr, Ipv4Addr, SocketAddr};
use std::num::NonZeroU32;

use axum::body::Body;
use axum::extract::ConnectInfo;
use axum::http::header::RETRY_AFTER;
use axum::http::{HeaderMap, Method, Request};
use rstest::rstest;
use serde_json::Value;
use uuid::Uuid;

use crate::config::Limits;
use crate::http::error::ApiError;
use crate::http::rates::{MAX_ADDRESSES, Rates, client_address, network};
use crate::tests::{Server, request};

/// @agent claude-opus-5-6
fn from(peer: &str, claimed: Option<&str>) -> Request<Body> {
    let mut request = request(Method::GET, "/server", None, Body::empty());
    let peer: IpAddr = peer.parse().unwrap();
    request
        .extensions_mut()
        .insert(ConnectInfo(SocketAddr::from((peer, 4000))));
    if let Some(claimed) = claimed {
        request
            .headers_mut()
            .insert("CF-Connecting-IP", claimed.parse().unwrap());
    }
    request
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn an_address_is_slowed_down_whatever_it_claims() {
    let server = Server::with(|config| {
        config.tunnel = Some("172.20.0.0/16".parse().unwrap());
        config.limits.address_requests = NonZeroU32::new(2).unwrap();
    })
    .await;

    for claimed in ["203.0.113.1", "203.0.113.2"] {
        let answer = server.send(from("198.51.100.7", Some(claimed))).await;
        assert_eq!(answer.status, 200);
    }
    let refused = server.send(from("198.51.100.7", Some("203.0.113.3"))).await;
    assert_eq!(refused.code(), (429, "too_many_requests"));
    let wait: u64 = refused.headers[RETRY_AFTER]
        .to_str()
        .unwrap()
        .parse()
        .unwrap();
    assert!((1..=60).contains(&wait), "{wait}");

    assert_eq!(server.send(from("198.51.100.8", None)).await.status, 200);
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn behind_the_tunnel_each_visitor_counts_alone() {
    let server = Server::with(|config| {
        config.tunnel = Some("172.20.0.0/16".parse().unwrap());
        config.limits.address_requests = NonZeroU32::new(1).unwrap();
    })
    .await;

    let visit = |visitor| server.send(from("172.20.0.3", Some(visitor)));

    assert_eq!(visit("203.0.113.1").await.status, 200);
    assert_eq!(visit("203.0.113.2").await.status, 200);
    assert_eq!(visit("203.0.113.1").await.status, 429);
}

/// @agent gemini-4-neon
#[tokio::test]
async fn ipv6_visitors_in_the_same_network_share_the_limit() {
    let server = Server::with(|config| {
        config.tunnel = Some("172.20.0.0/16".parse().unwrap());
        config.limits.address_requests = NonZeroU32::new(1).unwrap();
    })
    .await;

    assert_eq!(
        server
            .send(from("172.20.0.3", Some("2001:db8:1:2::1")))
            .await
            .status,
        200
    );
    assert_eq!(
        server
            .send(from("172.20.0.3", Some("2001:db8:1:2::2")))
            .await
            .status,
        429
    );
    assert_eq!(
        server
            .send(from("172.20.0.3", Some("2001:db8:1:3::1")))
            .await
            .status,
        200
    );
}

/// @agent gemini-4-neon
#[tokio::test]
async fn multiple_visitor_headers_are_refused() {
    let server = Server::with(|config| {
        config.tunnel = Some("172.20.0.0/16".parse().unwrap());
    })
    .await;
    let mut request = from("172.20.0.3", Some("203.0.113.1"));
    request
        .headers_mut()
        .append("CF-Connecting-IP", "203.0.113.2".parse().unwrap());

    let answer = server.send(request).await;
    assert_eq!(answer.code(), (400, "invalid_request"));
}

/// @agent gemini-4-neon
#[test]
fn address_table_stays_bounded() {
    let rates = Rates::new(&Limits::default());
    for i in 0..300_000u32 {
        let ip = IpAddr::V4(Ipv4Addr::from(0x0a00_0000 + i));
        rates.count_address_ip(ip).unwrap();
    }
    assert!(rates.address_count() <= MAX_ADDRESSES);
}

/// @agent gemini-4-neon
#[test]
fn full_tables_keep_the_newest_visitor_and_account() {
    let limits = Limits {
        address_requests: NonZeroU32::new(1).unwrap(),
        account_requests: NonZeroU32::new(1).unwrap(),
        ..Limits::default()
    };
    let rates = Rates::with_capacity(&limits, 16);

    for i in 0..16u32 {
        let ip = IpAddr::V4(Ipv4Addr::from(0x0a00_0000 + i));
        let account = Uuid::from_u128(u128::from(i) + 1);
        for _ in 0..8 {
            let _ = rates.count_address_ip(ip);
            let _ = rates.count_account(account);
        }
    }
    rates.forget_old();
    for i in 16..200u32 {
        let ip = IpAddr::V4(Ipv4Addr::from(0x0a00_0000 + i));
        let account = Uuid::from_u128(u128::from(i) + 1);
        let _ = rates.count_address_ip(ip);
        let _ = rates.count_account(account);
    }
    rates.forget_old();

    let late_ip = IpAddr::V4(Ipv4Addr::new(10, 1, 0, 1));
    assert!(rates.count_address_ip(late_ip).is_ok());
    rates.forget_old();
    assert!(matches!(
        rates.count_address_ip(late_ip),
        Err(ApiError::TooManyRequests(_))
    ));

    let late_account = Uuid::new_v4();
    assert!(rates.count_account(late_account).is_ok());
    rates.forget_old();
    assert!(matches!(
        rates.count_account(late_account),
        Err(ApiError::TooManyRequests(_))
    ));
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn an_account_is_slowed_down_from_every_address() {
    let server = Server::with(|config| {
        config.limits.account_requests = NonZeroU32::new(2).unwrap();
    })
    .await;
    let (key, token) = server.account().await;
    let (_, other) = server.account().await;

    let ask = |token: String, peer: &'static str| {
        let mut request = from(peer, None);
        *request.uri_mut() = "/items".parse().unwrap();
        request
            .headers_mut()
            .insert("Authorization", format!("Bearer {token}").parse().unwrap());
        server.send(request)
    };

    assert_eq!(ask(token.clone(), "198.51.100.1").await.status, 200);
    assert_eq!(ask(token.clone(), "198.51.100.2").await.status, 200);
    assert_eq!(ask(token.clone(), "198.51.100.3").await.status, 429);
    let signed = server.signed(&key, "DELETE /account", &Value::Null).await;
    assert_eq!(signed.status, 429);
    assert_eq!(ask(other, "198.51.100.3").await.status, 200);
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
#[rstest]
#[case::a_stranger("198.51.100.7", Some("203.0.113.1"), "198.51.100.7")]
#[case::the_tunnel("172.20.0.3", Some("203.0.113.1"), "203.0.113.1")]
#[case::the_tunnel_over_ipv6("::ffff:172.20.0.3", Some("2001:db8::1"), "2001:db8::1")]
#[case::the_tunnel_without_a_visitor("172.20.0.3", None, "172.20.0.3")]
#[case::the_tunnel_with_nonsense("172.20.0.3", Some("nonsense"), "172.20.0.3")]
fn the_visitor_is_believed_only_from_the_tunnel(
    #[case] peer: &str,
    #[case] claimed: Option<&str>,
    #[case] address: &str,
) {
    let mut headers = HeaderMap::new();
    if let Some(claimed) = claimed {
        headers.insert("CF-Connecting-IP", claimed.parse().unwrap());
    }
    let found = client_address(
        peer.parse().unwrap(),
        &headers,
        Some("172.20.0.0/16".parse().unwrap()),
    )
    .unwrap();
    assert_eq!(found, address.parse::<IpAddr>().unwrap());
}

/// @agent claude-opus-5-6
#[rstest]
#[case("203.0.113.1", "203.0.113.1")]
#[case("2001:db8:1:2:3:4:5:6", "2001:db8:1:2::")]
fn an_ipv6_visitor_counts_by_network(#[case] address: &str, #[case] counted: &str) {
    assert_eq!(
        network(address.parse().unwrap()),
        counted.parse::<IpAddr>().unwrap()
    );
}
