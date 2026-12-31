use rstest::rstest;
use serde_json::{from_value, json};

use crate::http::input::{Base64, DeviceName};

/// @agent claude-opus-5-6
#[rstest]
#[case("  Pixel 8 ", Some("Pixel 8"))]
#[case("日記", Some("日記"))]
#[case("   ", None)]
#[case("two\nlines", None)]
fn device_names(#[case] sent: &str, #[case] kept: Option<&str>) {
    let name = from_value::<DeviceName>(json!(sent)).ok().map(String::from);
    assert_eq!(name.as_deref(), kept);
}

/// @agent claude-opus-5-6
#[test]
fn a_device_name_has_at_most_64_characters() {
    assert!(from_value::<DeviceName>(json!("ä".repeat(64))).is_ok());
    assert!(from_value::<DeviceName>(json!("ä".repeat(65))).is_err());
}

/// @agent claude-opus-5-6
#[test]
fn bytes_travel_as_base64url_without_padding() {
    let bytes = Base64(vec![0xfb, 0xff, 0]);
    assert_eq!(json!(bytes), "-_8A");
    assert_eq!(from_value::<Base64>(json!("-_8A")).unwrap(), bytes);
    assert!(from_value::<Base64>(json!("+/8A")).is_err());
    assert!(from_value::<Base64>(json!("AA==")).is_err());
}
