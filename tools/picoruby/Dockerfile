# PicoRuby built for this machine from the Area512 firmware's source, for
# logic tests (see "Test the logic without the screen" in docs/app-development.md).
FROM emscripten/emsdk:6.0.5

RUN apt-get update \
  && apt-get install -y --no-install-recommends ruby ruby-dev rake \
  && rm -rf /var/lib/apt/lists/*

ARG AREA512_REF=cyd

WORKDIR /src

RUN git clone --depth 1 --branch "$AREA512_REF" \
    https://github.com/engneer-hamachan/area512.git \
  && cd area512 \
  && git submodule update --init --recursive --depth 1 --jobs 8 R2P2-ESP32

COPY host.rb host_cardputerzero.rb /src/

RUN cd /src/area512/R2P2-ESP32/components/picoruby-esp32/picoruby \
  && MRUBY_CONFIG=/src/host.rb rake \
  && cp build/host/bin/femtoruby /usr/local/bin/picoruby \
  && cp build/host/bin/picorbc /usr/local/bin/picorbc

# The CardputerZero's VM settings, for its apps: run.sh --cardputerzero.
RUN cd /src/area512/R2P2-ESP32/components/picoruby-esp32/picoruby \
  && MRUBY_CONFIG=/src/host_cardputerzero.rb MRUBY_BUILD_DIR=/src/build-cardputerzero rake \
  && cp /src/build-cardputerzero/host/bin/femtoruby /usr/local/bin/picoruby-cardputerzero

COPY prelude.rb prelude_cardputerzero_libraries.rb prelude_cardputerzero.rb run.sh /opt/logic-test/

WORKDIR /workspace
ENTRYPOINT ["sh", "/opt/logic-test/run.sh"]
