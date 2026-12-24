# 192g variant of pipeline.config.sh (2026-11-24) for isolates whose stage-00
# assemblers need more memory (first: Dub3-10_d0_59). Identical except
# ASSEMBLY_MAX_MEM. Use: CONFIG=$PWD/config/pipeline.config.192g.sh bin/run_pipeline.sh ...
# shellcheck shell=bash
# Single source of truth for paths and defaults. Sourced by every job script
# and the driver. Do not put logic here, only assignments.

# ----- Reference read locations (project convention) -----
ONT_READS_DIR=/net/feder/vol1/project/pa_promise/jeffrey/data/reads_qc/ont
ILLUMINA_READS_DIR=/net/feder/vol1/project/pa_promise/jeffrey/data/reads_qc/illumina

# ----- Pipeline root and run output root -----
# Branch hifiasm-metamdbg: points at this branch's own worktree, so a branch run uses the branch's
# scripts and writes to its own runs/ (main's runs/ holds the existing assemblies).
PIPELINE_ROOT=/net/feder/vol1/home/jncarey/repos/autocycler_pipeline_hifiasm-metamdbg
JOBS_DIR="${PIPELINE_ROOT}/jobs"
RUNS_DIR="${PIPELINE_ROOT}/runs"

# ----- Shared, project-wide assets (provisioned by bin/setup_shared_assets.sh) -----
SHARED_ASSETS_DIR="${PIPELINE_ROOT}/assets"
# Default Clair3 model — this fork is dedicated to pa_promise PROMISE-cohort
# isolates, currently all ONT R10.4.1 sup v4.3.0. Override per-isolate via an
# optional `clair3_model` column in samples.tsv if a future isolate differs.
CLAIR3_MODEL_DEFAULT=r1041_e82_400bps_sup_v430_bacteria_finetuned

# ----- Stage 00 (assembly) resource defaults — preserve dev values -----
ASSEMBLY_THREADS=8
ASSEMBLY_MAX_TIME=8h
ASSEMBLY_MAX_MEM=192g
ASSEMBLY_MAX_CONCURRENT=10            # per-isolate cap, passed to autocycler_sge.sh -C
GLOBAL_ASSEMBLY_MAX_CONCURRENT=20     # cluster-wide cap across isolates, enforced by driver

# ----- Stage 01-04 SGE PE slot counts (preserve dev values) -----
DNAAPLER_PE=4
DNAAPLER_TIME=12:00:00
DNAAPLER_MEM=4G

MEDAKA_PE=4
MEDAKA_TIME=12:00:00
MEDAKA_MEM=8G
# Medaka leaves a site unpolished if fewer reads than this are usable there (mapping
# quality above 0). Medaka's own default is 0, which let 1-3 reads write errors into long
# identical repeats of 018-003_V1_12. There is no published minimum for bacterial genomes;
# 20 is the default depth cutoff of the ARTIC (viral amplicon) pipeline.
MEDAKA_MIN_DEPTH=20

POLISH_PE=10
POLISH_TIME=12:00:00
POLISH_MEM=2G

QC_PE=8
QC_TIME=12:00:00
QC_MEM=4G

# ----- Cleanup policy -----
# When false, intermediate BAMs / index files are removed after stage 04.
KEEP_INTERMEDIATE_BAMS=true
