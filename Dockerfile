# EPICS 7 Base Dockerfile

#  build args
#   EPICS_TARGET_ARCH: the epics cross compile target platform
#     note that linux-x86_64 is shortened to linux and is the default
#   EPICS_HOST_ARCH: the epics host architecture name
#   BASE_IMAGE: can be used to bring in cross compilation tools e.g RTEMS BSP

# warning - also change .github/workflows/build.yml when changing the base image
ARG BASE_IMAGE=fedora:43
ARG RUNTIME_BASE=fedora:43

##### developer stage ##########################################################
FROM ${BASE_IMAGE} AS developer

ARG EPICS_TARGET_ARCH=linux-x86_64
ARG EPICS_HOST_ARCH=linux-x86_64

# environment variables - IMPORTANT: must be duplicated in the runtime stage
ENV EPICS_VERSION=7.0.10
ENV EPICS_TARGET_ARCH=${EPICS_TARGET_ARCH}
ENV EPICS_HOST_ARCH=${EPICS_HOST_ARCH}
ENV EPICS_ROOT=/epics
ENV EPICS_BASE=${EPICS_ROOT}/epics-base
ENV SUPPORT ${EPICS_ROOT}/support
ENV IOC ${EPICS_ROOT}/ioc
ENV PATH=/venv/bin:${EPICS_BASE}/bin/${EPICS_HOST_ARCH}:${PATH}
ENV LD_LIBRARY_PATH=${EPICS_BASE}/lib/${EPICS_HOST_ARCH}
ENV UV_PYTHON_INSTALL_DIR=/python

# install build tools and utilities
RUN dnf upgrade -y && dnf install -y git make perl python uv libevent-devel

# get and build EPICS base
# podman cp epics jovial_kare:/epics
COPY epics ${EPICS_ROOT}
RUN git clone https://github.com/epics-base/epics-base \
        --branch ${EPICS_VERSION} -q  ${EPICS_BASE} && \
    bash ${EPICS_ROOT}/scripts/patch-epics-base.sh
RUN make -C ${EPICS_BASE} -j $(nproc); make -C ${EPICS_BASE} clean

# build pvxs
RUN bash ${EPICS_ROOT}/scripts/make_pvxs.sh
ENV PATH=${EPICS_ROOT}/support/pvxs/bin/${EPICS_HOST_ARCH}:${PATH}

# create a venv for IOCs to install ibek
RUN uv python install default && uv venv --managed-python /venv
