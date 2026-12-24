#!/usr/bin/env bash
#$ -S /bin/bash
#$ -cwd
#$ -V
#$ -j y
# qsub -N, -o, -pe, -l h_rt, -l mem_free, and -v are set by the driver.
#
# Stage 02: long-read polishing with Medaka.
# Required env: CONFIG, ISOLATE

set -euo pipefail
source ~/miniforge3/etc/profile.d/conda.sh

: "${CONFIG:?CONFIG not set}"
: "${ISOLATE:?ISOLATE not set}"

source "$CONFIG"
source "${PIPELINE_ROOT}/bin/lib/common.sh"
parse_samples "${PIPELINE_ROOT}/config/samples.tsv"
resolve_isolate "$ISOLATE"

require_stage_done "$ISOLATE_RUN_DIR" "01"
threads="${NSLOTS:-${MEDAKA_PE}}"

conda activate medaka
module load samtools/1.22 minimap2/2.26 htslib/1.22 bcftools/1.22

INPUT_ASSEMBLY="${ISOLATE_RUN_DIR}/dnaapler/dnaapler_reoriented.fasta"
LONG_READS="${ISOLATE_ONT_FASTQ}"

cd "${ISOLATE_RUN_DIR}"
OUT_DIR="${ISOLATE_RUN_DIR}/medaka"

# Clear this stage's marker from any earlier run, so stage 03 cannot go ahead if this run stops.
rm -f "$(stage_sentinel "$ISOLATE_RUN_DIR" "02")"

# medaka_consensus silently reuses an alignment or predictions left in its output
# folder, even if they came from a different model or genome. Stop instead.
if [[ -e "${OUT_DIR}/calls_to_draft.bam" || -e "${OUT_DIR}/consensus_probs.hdf" ]]; then
    log_error "${OUT_DIR} already holds medaka output. Rename or remove that folder, then rerun."
    exit 1
fi

# --bacteria picks the bacterial model that fits the basecaller named in the reads,
# and exits with an error if none does. A medaka_model column in samples.tsv overrides it.
if [[ -n "$ISOLATE_MEDAKA_MODEL" ]]; then
    model_options=(-m "$ISOLATE_MEDAKA_MODEL")
else
    model_options=(--bacteria)
fi

log_info "Medaka polishing ${ISOLATE} with ${model_options[*]}, minimum depth ${MEDAKA_MIN_DEPTH} (threads=${threads})"

# Step 1: align the reads, predict each base, and write a genome with no depth cutoff
# (kept for comparison only).
medaka_consensus \
    -i "$LONG_READS" \
    -d "$INPUT_ASSEMBLY" \
    -t "${threads}" \
    -o "$OUT_DIR" \
    -p consensus_no_min_depth \
    "${model_options[@]}"

# Step 2: write the genome again from the same predictions, leaving the draft unchanged
# wherever fewer than MEDAKA_MIN_DEPTH reads are usable. medaka_consensus cannot pass --min_depth.
medaka sequence \
    --threads "${threads}" \
    --min_depth "${MEDAKA_MIN_DEPTH}" \
    "${OUT_DIR}/consensus_probs.hdf" \
    "$INPUT_ASSEMBLY" \
    "${OUT_DIR}/consensus.fasta"

mark_stage_done "$ISOLATE_RUN_DIR" "02"
log_info "Medaka complete: ${ISOLATE_RUN_DIR}/medaka/consensus.fasta"
