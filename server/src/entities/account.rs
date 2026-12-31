use sea_orm::entity::prelude::*;

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
#[sea_orm::model]
#[derive(Clone, Debug, PartialEq, Eq, DeriveEntityModel)]
#[sea_orm(table_name = "account")]
pub struct Model {
    #[sea_orm(primary_key, auto_increment = false)]
    pub id: Uuid,
    #[sea_orm(column_type = "Binary(32)", unique)]
    pub public_key: Vec<u8>,
    pub created_at: TimeDateTime,
    pub last_number: u64,
    pub items: u32,
    pub bytes: u64,
}

impl ActiveModelBehavior for ActiveModel {}
