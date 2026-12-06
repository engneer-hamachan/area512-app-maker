# The emulator of the CardputerZero: area512-zero-app, the runtime of its apps,
# built for the browser. Its build context is emulator/, and compose.yaml adds
# the project's area512-zero-app/ as the context area512-zero-app.
FROM emscripten/emsdk:6.0.5 AS wasm-build

RUN apt-get update \
  && apt-get install -y --no-install-recommends ruby rake \
  && rm -rf /var/lib/apt/lists/*

ARG AREA512_REF=cyd

WORKDIR /src

# area512-zero-app takes PicoRuby, M5GFX and the manifest reader from area512.
RUN git clone --depth 1 --branch "$AREA512_REF" \
    https://github.com/engneer-hamachan/area512.git \
  && cd area512 \
  && git submodule update --init --depth 1 components/m5gfx \
  && git submodule update --init --recursive --depth 1 --jobs 8 R2P2-ESP32

COPY --from=area512-zero-app src /src/area512-zero-app/src
COPY --from=area512-zero-app mrbgems /src/area512-zero-app/mrbgems
COPY cardputerzero /src/emulator-cardputerzero

ENV AREA512_SOURCE_PATH=/src/area512 \
    AREA512_ZERO_APP_PATH=/src/area512-zero-app \
    AREA512_EMULATOR_PATH=/src/emulator-cardputerzero \
    AREA512_EMULATOR_OUTPUT_PATH=/build

RUN cd /src/area512/R2P2-ESP32/components/picoruby-esp32/picoruby \
  && MRUBY_CONFIG=/src/emulator-cardputerzero/build_config/area512_zero_wasm.rb rake

RUN make -j"$(nproc)" -f /src/emulator-cardputerzero/Makefile

FROM python:3.13-slim

COPY --from=wasm-build /build/web /srv/emulator/web
COPY web/common /srv/emulator/web
COPY web/cardputerzero /srv/emulator/web
COPY server.py /srv/emulator/

EXPOSE 8080

CMD ["python3", "/srv/emulator/server.py"]
