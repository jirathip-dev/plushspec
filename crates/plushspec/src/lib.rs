mod error;
pub mod gait;
mod outfit;
mod scene;
pub mod sdf;
pub mod types;

pub use gait::{GaitPose, sample_gait};
pub use sdf::{
    LightingInput, LightingResult, Vec3, aces_film, evaluate_plush, evaluate_plush_lighting,
    evaluate_primitive, sd_capsule, sd_cylinder, sd_ellipsoid, sd_round_box, sd_round_cone,
    sd_sphere, smin,
};
pub use types::{
    EarStyle, FootwearStyle, OutfitAccessories, OutfitPalette, PlushAccessories, PlushEars,
    PlushGait, PlushMood, PlushOutfit, PlushPalette, PlushPrimitive, PlushProportions,
    PlushSkeleton, PlushSpec, PlushSpecError, PlushTail, PlushVoiceProfile, PrimitiveKind,
    SUPPORTED_SCHEMA_VERSION, SceneBackdrop, SceneCameraSpec, SceneLightingSpec, SceneSpec,
    SceneWaypoint, TailStyle,
};
