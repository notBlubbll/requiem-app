use serde::Deserialize;

pub mod channel;
pub mod component;
pub mod embed;
pub mod guild;
pub mod id;
pub mod member;
pub mod message;
pub mod permissions;
pub mod user;
pub mod user_profile;

pub use channel::Channel;

/// Accepts an explicit `null` for a field that has a default. `#[serde(default)]`
/// alone only covers a missing key; Spacebar sends nulls for several counters.
pub fn null_to_default<'de, D, T>(deserializer: D) -> Result<T, D::Error>
where
    D: serde::Deserializer<'de>,
    T: serde::Deserialize<'de> + Default,
{
    Ok(Option::<T>::deserialize(deserializer)?.unwrap_or_default())
}
pub mod application_command;
pub use component::Component;
pub use embed::{
    Attachment,
    Embed,
    EmbedAuthor,
    EmbedField,
    EmbedFooter,
    EmbedMedia,
    EmbedProvider,
};
pub use guild::{
    CustomEmoji,
    Guild,
    Role,
    RoleColors,
    RoleStyle,
};
pub use id::{
    Id,
    marker,
};
pub use member::GuildMember;
pub use message::{
    Message,
    Reaction,
    ReactionEmoji,
    embed_timestamp,
};
pub use permissions::{
    PermissionOverwrite,
    Permissions,
};
pub use user::{
    PrimaryGuild,
    User,
};
pub use user_profile::UserProfile;
