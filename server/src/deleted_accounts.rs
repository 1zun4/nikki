use std::io;
use std::path::PathBuf;

use tokio::fs::{File, OpenOptions, read_to_string};
use tokio::io::AsyncWriteExt;
use uuid::Uuid;

/// @agent claude-opus-5-6
pub struct DeletedAccounts(PathBuf);

impl DeletedAccounts {
    pub fn new(path: PathBuf) -> Self {
        Self(path)
    }

    pub async fn open(&self) -> io::Result<File> {
        OpenOptions::new()
            .create(true)
            .append(true)
            .open(&self.0)
            .await
    }

    pub async fn add(&self, id: Uuid) -> io::Result<()> {
        let mut file = self.open().await?;
        file.write_all(format!("{id}\n").as_bytes()).await?;
        file.sync_all().await
    }

    pub async fn ids(&self) -> io::Result<Vec<Uuid>> {
        let text = read_to_string(&self.0).await?;
        Ok(text.lines().filter_map(|line| line.parse().ok()).collect())
    }
}
