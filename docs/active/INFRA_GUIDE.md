# Setup and execution

Clone the public repository and follow the setup instructions in its README. Run the experiment commands from the checkout root. Set the dataset and output paths for your environment. Record the commit and configuration with each run so the same setup can be used on another computer.

For remote compute, use the access procedure provided by the machine administrator. Keep account details, server addresses, and local configuration outside the repository.

- [Project README](../../README.md)
- [Documentation index](../README.md)
- [Dataset versioning with Git LFS](../operations/DATASET_LFS_UPLOAD.md)

## Local configuration for optional lab scripts

Set these environment variables in the shell where the relevant scripts run.

- `VLC_RX_USRP_ADDRESS` and `VLC_TX_USRP_ADDRESS` select the receive and
  transmit radios for the GNU Radio acquisition flowgraph.
- `VLC_WORKSPACE_ROOT` points to the local research workspace. It defaults
  to the current account's home directory.
- `VLC_REFERENCE_WORKSPACE_ROOT` points to a separate workspace for historical
  reference runs, when needed. It defaults to `VLC_WORKSPACE_ROOT` or the home
  directory.
- `VLC_BLOCKING_CONTAINER` is the name of the separate job that
  `scripts/ops/v3_launchers/trigger_v3fc_e1gauss.sh` waits for on a shared GPU.
- `VLC_NTFY_URL` supplies an optional notification endpoint. The launch scripts
  can run with notifications disabled.

Keep machine addresses, endpoints, and account-specific settings in local
configuration.
