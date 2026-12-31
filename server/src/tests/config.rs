use figment::Jail;
use rstest::rstest;

use crate::config::{Config, ConfigError, SignUp};

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
#[allow(clippy::result_large_err)]
fn with(variables: &[(&str, &str)], check: impl Fn(Result<Config, ConfigError>)) {
    Jail::expect_with(|jail| {
        for (name, value) in variables {
            jail.set_env(name, value);
        }
        check(Config::from_env());
        Ok(())
    });
}

const NEEDED: [(&str, &str); 3] = [
    ("DATABASE_URL", "mysql://nikki@db/nikki"),
    ("PUBLIC_HOST", "nikki.example.org"),
    ("DELETED_ACCOUNTS", "/data/deleted-accounts"),
];

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
#[test]
fn nobody_can_sign_up_unless_told_otherwise() {
    with(&NEEDED, |config| {
        let config = config.unwrap();
        assert_eq!(config.sign_up, SignUp::Closed);
        assert!(config.tunnel.is_none());
        assert_eq!(config.limits.request_bytes.get(), 1024 * 1024);
    });
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
#[test]
fn everything_can_be_set() {
    let set = [
        ("SIGN_UP", "invite"),
        ("TUNNEL", "172.20.0.0/16"),
        ("LISTEN", "127.0.0.1:9000"),
        ("ACCOUNT_BYTES", "1000"),
        ("ADDRESS_REQUESTS_PER_MINUTE", "5"),
    ];
    with(&[&NEEDED[..], &set].concat(), |config| {
        let config = config.unwrap();
        assert_eq!(config.sign_up, SignUp::Invite);
        assert!(config.tunnel.is_some());
        assert_eq!(config.listen.port(), 9000);
        assert_eq!(config.limits.account_bytes.get(), 1000);
        assert_eq!(config.limits.address_requests.get(), 5);
    });
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
#[rstest]
#[case("SIGN_UP", "everybody")]
#[case("TUNNEL", "cloudflared")]
#[case("LISTEN", "8080")]
#[case("REQUEST_BYTES", "0")]
#[case("ITEM_BYTES", "0")]
#[case("ACCOUNT_ITEMS", "0")]
#[case("ACCOUNT_ITEMS", "many")]
#[case("ACCOUNT_BYTES", "0")]
#[case("ACCOUNT_SESSIONS", "0")]
#[case("ACCOUNT_REQUESTS_PER_MINUTE", "0")]
#[case("ADDRESS_REQUESTS_PER_MINUTE", "0")]
#[case("DATABASE_URL", "   ")]
#[case("PUBLIC_HOST", "   ")]
#[case("PUBLIC_HOST", "nikki.example.org\nevil")]
#[case("DELETED_ACCOUNTS", " ")]
fn a_bad_value_names_its_variable(#[case] name: &str, #[case] value: &str) {
    with(&[&NEEDED[..], &[(name, value)]].concat(), |config| {
        let message = config.unwrap_err().to_string();
        assert!(message.to_uppercase().contains(name), "{message}");
    });
}

/// @agent claude-opus-5-6
#[rstest]
#[case(0)]
#[case(1)]
#[case(2)]
fn a_missing_value_is_named(#[case] missing: usize) {
    let mut set = NEEDED.to_vec();
    let (name, _) = set.remove(missing);
    with(&set, |config| {
        let message = config.unwrap_err().to_string();
        assert!(message.to_uppercase().contains(name), "{message}");
    });
}

/// @agent gemini-4-neon
#[test]
#[allow(clippy::result_large_err)]
fn invite_needs_only_the_database_url() {
    Jail::expect_with(|jail| {
        jail.set_env("DATABASE_URL", "mysql://nikki@db/nikki");
        assert_eq!(
            Config::database_url_from_env().unwrap(),
            "mysql://nikki@db/nikki"
        );
        Ok(())
    });
}
