# CONTEXT {'gpu_vendor': 'AMD', 'guest_os': 'UBUNTU'}
###############################################################################
#
# MIT License
#
# Copyright (c) 2025 Advanced Micro Devices, Inc.
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all
# copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
# SOFTWARE.
#
#################################################################################
# vLLM on one node, as MAD builds it. docs/images.md explains it all.
#
# The base is a vLLM release image (vllm/vllm-openai-rocm), which is its own stack: this build installs
# nothing. compat/ (rocm.yaml, and one file per ROCm release) records one entry per vLLM release
# (vllm-0.33, vllm-0.34, ...): its docker image and the wheels it is made of. The build reads the entry
# of its base and says at the end whether the image is verified (compat/rocm.yaml `verified`). From
# the MAD root:
#
#   docker build -f docker/vllm.ubuntu.amd.Dockerfile -t mad/vllm .                      # the default stack
#   ... --build-arg BASE_DOCKER=vllm/vllm-openai-rocm:v0.34.0                             # vLLM 0.34
#   ... --build-arg BASE_DOCKER=<a vLLM image rocm.yaml does not record>                 # as it ships, not verified

ARG BASE_DOCKER=vllm/vllm-openai-rocm:v0.33.0@sha256:4fcd39b758b660c4e9c345c021e2ea8f0ccdb31e3c32507d676cc3005ae83fba

FROM ${BASE_DOCKER}
ARG BASE_DOCKER
# The ROCm release in compat/rocm.yaml: by default the one that records the base.
ARG ROCM=
ARG MAD_SYSTEM_GPU_ARCHITECTURE=

# One build argument per component: `check` in scripts/common/rocm/rocm.py requires this Dockerfile to
# declare each. No step reads them: the base holds every component.

ARG ROCM_SDK= TORCH= TORCHVISION= TORCHAUDIO= TORCH_C_DLPACK_EXT= TRITON= FLASH_ATTN= AITER= FLYDSL= AMDSMI= TILELANG= MOONCAKE= VLLM=
SHELL ["/bin/bash", "-eo", "pipefail", "-c"]
USER root

# The stack of the base: the entry compat/ records for it, as plain variables in /opt/mad/rocm.env
# (TORCH_VERSION, VLLM_VERSION, ...). The build prints them, and whether this combination is verified
# (compat/rocm.yaml `verified`).

COPY compat/rocm.yaml compat/rocm-*.yaml /opt/mad/compat/
COPY scripts/common/rocm/rocm.py /opt/mad/rocm.py
RUN python3 /opt/mad/rocm.py resolve --framework vllm --matrix /opt/mad/compat/rocm.yaml --out /opt/mad \
      --rocm "$ROCM" --gfx "$MAD_SYSTEM_GPU_ARCHITECTURE" --base "$BASE_DOCKER"

# The image's checks (compat/rocm.yaml `checks`), and whether it holds what was verified (the verdict
# also goes into /opt/mad/rocm.env, which stays in the image: what it was built with).
RUN cat /opt/mad/checks.sh; bash /opt/mad/checks.sh; pip3 list; \
    python3 /opt/mad/rocm.py verify --out /opt/mad
ENV WORKSPACE_DIR=/workspace
RUN mkdir -p $WORKSPACE_DIR
WORKDIR $WORKSPACE_DIR
ENTRYPOINT [""]
