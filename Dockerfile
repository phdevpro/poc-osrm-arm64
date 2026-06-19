# =============================================================================
# osrm-backend v5.27.1 - build da sorgente, NATIVO per linux/arm64 (Oracle Ampere).
# Repo pubblico dedicato: contiene SOLO questa ricetta di build (nessun dato sensibile).
# GitHub Actions builda su runner ARM nativo e pubblica su GHCR.
# Basato sul Dockerfile UFFICIALE Project-OSRM/osrm-backend v5.27.1/docker/Dockerfile.
# Profili Lua in /opt (=> /opt/car.lua). Binari in /usr/local/bin.
# =============================================================================

# -----------------------------------------------------------------------------
# STAGE 1: builder
# -----------------------------------------------------------------------------
FROM debian:bullseye-slim AS builder

ARG OSRM_VERSION=v5.27.1
ARG BUILD_CONCURRENCY

RUN mkdir -p /src && mkdir -p /opt

RUN apt-get update && \
    apt-get -y --no-install-recommends install \
        ca-certificates cmake make git gcc g++ \
        libbz2-dev libxml2-dev wget \
        libzip-dev libboost1.74-all-dev \
        lua5.4 liblua5.4-dev \
        -o APT::Install-Suggests=0 -o APT::Install-Recommends=0 && \
    rm -rf /var/lib/apt/lists/*

# oneTBB da sorgente -> /usr/local (poi copiata nel runstage).
RUN NPROC=${BUILD_CONCURRENCY:-$(nproc)} && \
    ldconfig /usr/local/lib && \
    git clone --branch v2021.3.0 --single-branch https://github.com/oneapi-src/oneTBB.git && \
    cd oneTBB && \
    mkdir build && cd build && \
    cmake -DTBB_TEST=OFF -DCMAKE_BUILD_TYPE=Release .. && \
    cmake --build . -j${NPROC} && \
    cmake --install .

RUN git clone --branch ${OSRM_VERSION} --single-branch --depth 1 \
        https://github.com/Project-OSRM/osrm-backend.git /src

WORKDIR /src

RUN NPROC=${BUILD_CONCURRENCY:-$(nproc)} && \
    echo "Building OSRM ${OSRM_VERSION}" && \
    git show --format="%H" | head -n1 > /opt/OSRM_GITSHA && \
    mkdir -p build && cd build && \
    cmake .. \
        -DCMAKE_BUILD_TYPE=Release \
        -DENABLE_ASSERTIONS=Off \
        -DBUILD_TOOLS=Off \
        -DENABLE_LTO=On && \
    make -j${NPROC} install && \
    cd ../profiles && \
    cp -r * /opt && \
    strip /usr/local/bin/* && \
    rm -rf /src /usr/local/lib/libosrm*

# -----------------------------------------------------------------------------
# STAGE 2: runtime
# -----------------------------------------------------------------------------
FROM debian:bullseye-slim AS runstage

COPY --from=builder /usr/local /usr/local
COPY --from=builder /opt /opt

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        libboost-program-options1.74.0 libboost-regex1.74.0 \
        libboost-date-time1.74.0 libboost-chrono1.74.0 \
        libboost-filesystem1.74.0 libboost-iostreams1.74.0 \
        libboost-system1.74.0 libboost-thread1.74.0 \
        expat liblua5.4-0 && \
    rm -rf /var/lib/apt/lists/* && \
    ldconfig /usr/local/lib

RUN /usr/local/bin/osrm-extract   --help && \
    /usr/local/bin/osrm-partition --help && \
    /usr/local/bin/osrm-customize --help && \
    /usr/local/bin/osrm-routed    --help && \
    test -f /opt/car.lua

WORKDIR /opt

EXPOSE 5000
