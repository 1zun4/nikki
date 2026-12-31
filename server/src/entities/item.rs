use sea_orm::entity::prelude::*;

/// @agent claude-opus-5-6
#[sea_orm::model]
#[derive(Clone, Debug, PartialEq, Eq, DeriveEntityModel)]
#[sea_orm(table_name = "item")]
pub struct Model {
    #[sea_orm(primary_key, auto_increment = false)]
    pub account_id: Uuid,
    #[sea_orm(primary_key, auto_increment = false, column_type = "Binary(32)")]
    pub id: Vec<u8>,
    pub number: u64,
    pub size: u32,
    #[sea_orm(column_type = "custom(\"mediumblob\")")]
    pub data: Vec<u8>,
}

impl ActiveModelBehavior for ActiveModel {}
