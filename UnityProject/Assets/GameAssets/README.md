# Imported game assets

Run `bash tools/unity/stage_assets.sh` from the repository root to stage the repository's locally stored licensed GLB models and textures here. The Unity migration CI downloads the additional CC0 office/commercial buildings and detailed car, validates their GLB headers, and commits those files to the private repository. All game assets must be bundled locally for offline play.
