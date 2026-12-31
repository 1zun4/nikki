#[cfg(unix)]
use std::fs::Permissions;
use std::io;
#[cfg(unix)]
use std::os::unix::fs::PermissionsExt;
use std::path::PathBuf;

use tokio::fs::{File, OpenOptions, read_to_string, set_permissions};
use tokio::io::AsyncWriteExt;
use uuid::Uuid;

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
pub struct DeletedAccounts(PathBuf);

impl DeletedAccounts {
    pub fn new(path: PathBuf) -> Self {
        Self(path)
    }

    pub async fn open(&self) -> io::Result<File> {
        let mut options = OpenOptions::new();
        options.create(true).append(true);
        #[cfg(unix)]
        options.mode(0o600);
        let file = options.open(&self.0).await?;
        #[cfg(unix)]
        set_permissions(&self.0, Permissions::from_mode(0o600)).await?;
        Ok(file)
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
