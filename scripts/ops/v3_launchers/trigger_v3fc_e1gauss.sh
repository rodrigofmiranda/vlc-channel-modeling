#!/usr/bin/env bash
# Treina o full-circle com decoder gaussiano e aguarda a fila da GPU.
# Use setsid/nohup para manter o processo após fechar o terminal.
set -u
REPO=${VLC_WORKSPACE_ROOT:-$HOME}/cVAe_2026_full_square_v3det
WORKDIR=/workspace/2026/feat_seq_bigru_residual_cvae
OUT=outputs/v3fc_e1gauss_20260617
TAG=GAUSS_e1   # regex: casa os dois braços (light + heavy)
PRESET=v3_g6_aligned_s35c_gauss

send() { [ -z "${VLC_NTFY_URL:-}" ] || curl -fsS -H "Title: $1" -d "$2" -- "${VLC_NTFY_URL:-}" >/dev/null 2>&1 || true; }

# A fila inclui um job externo, configurado pelo operador.
: "${VLC_BLOCKING_CONTAINER:?Set VLC_BLOCKING_CONTAINER to the name of the job sharing the GPU}"
contains_blocking_job() { grep -Fxq -- "$VLC_BLOCKING_CONTAINER" <<< "$1"; }
contains_v3_job() {
  grep -vx 'cvae_v3fc_e1gauss' <<< "$1" | grep -qiE 'cvae_v3(fc|fs|_s|_)'
}
blocking_job_seen=0
while true; do
  active_jobs=$(docker ps --format '{{.Names}}') || exit 1
  if contains_blocking_job "$active_jobs"; then
    blocking_job_seen=1
  elif [ "$blocking_job_seen" = 1 ]; then
    send "Job anterior finalizado" "O job anterior liberou seu slot na GPU."
    blocking_job_seen=0
  fi
  if ! contains_blocking_job "$active_jobs" && ! contains_v3_job "$active_jobs"; then
    break
  fi
  sleep 120
done
send "▶️ E1 gauss FC — slot liberou, lançando 2 braços" "GPU livre; subindo full-circle Gaussiano: light (s35c) + heavy (W9/h128/2L)."

mkdir -p "$REPO/$OUT"
docker run -d --rm --name cvae_v3fc_e1gauss \
  --runtime=nvidia --security-opt apparmor=unconfined \
  -e NVIDIA_VISIBLE_DEVICES=all -e NVIDIA_DRIVER_CAPABILITIES=compute,utility \
  -e VLC_NTFY_URL \
  -e TF_CPP_MIN_LOG_LEVEL=2 -e CVAE_BOOTSTRAP_PLOT_DEPS=0 \
  -e CVAE_DETERMINISTIC=1 -e CVAE_DET_OPDET=0 -e CVAE_DET_SETSEED=0 \
  -u "$(id -u):$(id -g)" -e HOME="$WORKDIR" \
  -e CVAE_DECODER_LOGVAR_CLAMP_LO=-6.61 -e CVAE_DECODER_LOGVAR_CLAMP_HI=-0.54 \
  -v /etc/passwd:/etc/passwd:ro -v /etc/group:/etc/group:ro \
  -v "$REPO":"$WORKDIR" \
  -v ${VLC_WORKSPACE_ROOT:-$HOME}/cVAe_2026_full_square/.pydeps:"$WORKDIR"/.pydeps \
  -v ${VLC_WORKSPACE_ROOT:-$HOME}/1-Data:/data:ro \
  -w "$WORKDIR" \
  --entrypoint bash vlc/tf25-gpu-ready:1 -lc "
    source scripts/ops/container_bootstrap_python.sh 2>/dev/null || true
    export PYTHONPATH=\$PWD
    python -u -m src.protocol.run \
      --dataset_root /data/Dataset/V3/FULL_CIRCLE_2026_V3_ORGANIZED \
      --output_base $OUT --protocol configs/protocol_v3fc_cross_train.json \
      --train_once_eval_all --grid_preset $PRESET --grid_tag $TAG \
      --seed 33 --no_data_reduction --stat_tests --stat_mode quick --stat_seed 42 \
      --train_regime_diagnostics_focus_only_0p8m 0 > $OUT/run_train.log 2>&1
    curl -fsS -H '✅ E1 gauss FC — treino ok' -d 'treino 36 ok; iniciando inferência 63' -- \"\${VLC_NTFY_URL:-}\" >/dev/null 2>&1 || true
    unset CVAE_DETERMINISTIC CVAE_DET_OPDET CVAE_DET_SETSEED
    MODEL_DIR=\$(ls -d $OUT/exp_*/train 2>/dev/null | tail -1)
    python -u -m src.protocol.run \
      --dataset_root /data/Dataset/V3/FULL_CIRCLE_2026_V3_ORGANIZED \
      --output_base $OUT --protocol configs/protocol_v3fc_cross_evalall.json \
      --train_once_eval_all --reuse_model_run_dir \"\$MODEL_DIR\" \
      --grid_preset $PRESET --grid_tag $TAG \
      --seed 33 --no_data_reduction --stat_tests --stat_mode quick --stat_seed 42 \
      --train_regime_diagnostics_focus_only_0p8m 0 > $OUT/run_eval63.log 2>&1
    curl -fsS -H '🏁 E1 gauss FC — TUDO pronto (light+heavy)' -d 'mapa cross-distance 63 dos 2 braços Gaussianos pronto; compare gates vs campeao MDN s35c' -- \"\${VLC_NTFY_URL:-}\" >/dev/null 2>&1 || true
  "
send "▶️ E1 gauss FC — container no ar" "cvae_v3fc_e1gauss iniciado (2 braços: light s35c + heavy W9/h128/2L). Avisa quando terminar."
