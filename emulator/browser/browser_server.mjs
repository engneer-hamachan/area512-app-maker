// Keeps one emulator open in headless Chromium, so that the state of the device
// survives between `area512` commands.
import http from 'node:http';
import fs from 'node:fs/promises';
import path from 'node:path';

import { chromium } from 'playwright-core';

const EMULATOR_URL = process.env.AREA512_EMULATOR_URL ?? 'http://emulator:8080';
const CONTROL_PORT = 9000;
const BOOT_TIMEOUT_MILLISECONDS = 60000;
const CONNECTION_RETRY_MILLISECONDS = 500;
// The firmware reads the touch panel every 10 ms and ends a touch after 3 reads
// without it, or a drag after 6.
const TOUCH_HOLD_MILLISECONDS = 60;
const TOUCH_END_MILLISECONDS = 100;
const DRAG_STEP_MILLISECONDS = 20;
const DRAG_STEP_COUNT = 10;

// SharedArrayBuffer needs a secure origin, which http://emulator:8080 is not.
const browser = await chromium.launch({
  args: [`--unsafely-treat-insecure-origin-as-secure=${EMULATOR_URL}`],
});

const page = await browser.newPage();
const pageErrors = [];

page.on('pageerror', (error) => pageErrors.push(error.message));
page.on('console', (message) => {
  if (message.type() === 'error' || message.type() === 'warning') {
    pageErrors.push(message.text());
  }
});

// The page that `reboot` opens again. On the CardputerZero it names the app
// to run.
let emulatorPageUrl = EMULATOR_URL;

const sleep = (milliseconds) => new Promise((resolve) => setTimeout(resolve, milliseconds));

async function requireTouchScreen() {
  const isTouchScreen = await page.evaluate(() => 'pressTouch' in window.area512Emulator);

  if (!isTouchScreen) {
    throw new Error('this board has no touch screen');
  }
}

function pressTouch(touchScreenX, touchScreenY) {
  return page.evaluate(
    ([pressedTouchScreenX, pressedTouchScreenY]) =>
      window.area512Emulator.pressTouch(pressedTouchScreenX, pressedTouchScreenY),
    [touchScreenX, touchScreenY],
  );
}

async function releaseTouch() {
  await page.evaluate(() => window.area512Emulator.releaseTouch());
  await sleep(TOUCH_END_MILLISECONDS);
}

async function openEmulator() {
  const deadline = Date.now() + BOOT_TIMEOUT_MILLISECONDS;

  for (;;) {
    try {
      await page.goto(emulatorPageUrl);
      break;
    } catch (error) {
      if (Date.now() > deadline) {
        throw error;
      }

      await new Promise((resolve) => setTimeout(resolve, CONNECTION_RETRY_MILLISECONDS));
    }
  }

  await page.waitForFunction(
    () => window.area512Emulator?.isBooted(),
    null,
    { timeout: BOOT_TIMEOUT_MILLISECONDS },
  );
}

const commandHandlers = {
  async key({ keyCombinations }) {
    for (const keyNames of keyCombinations) {
      const wasPressed = await page.evaluate(
        (names) => window.area512Emulator.pressKey(names),
        keyNames,
      );

      if (!wasPressed) {
        throw new Error(`unknown key: ${keyNames.join('+')}`);
      }
    }

    return '';
  },
  async tap({ touchScreenX, touchScreenY }) {
    await requireTouchScreen();
    await pressTouch(touchScreenX, touchScreenY);
    await sleep(TOUCH_HOLD_MILLISECONDS);
    await releaseTouch();

    return '';
  },
  async drag({ fromTouchScreenX, fromTouchScreenY, toTouchScreenX, toTouchScreenY }) {
    await requireTouchScreen();
    await pressTouch(fromTouchScreenX, fromTouchScreenY);
    await sleep(TOUCH_HOLD_MILLISECONDS);

    for (let stepIndex = 1; stepIndex <= DRAG_STEP_COUNT; stepIndex++) {
      await pressTouch(
        Math.round(fromTouchScreenX + (toTouchScreenX - fromTouchScreenX) * stepIndex / DRAG_STEP_COUNT),
        Math.round(fromTouchScreenY + (toTouchScreenY - fromTouchScreenY) * stepIndex / DRAG_STEP_COUNT),
      );
      await sleep(DRAG_STEP_MILLISECONDS);
    }

    await sleep(TOUCH_HOLD_MILLISECONDS);
    await releaseTouch();

    return '';
  },
  async type({ text }) {
    await page.evaluate((typedText) => window.area512Emulator.typeText(typedText), text);

    return '';
  },
  async screenshot({ outputPath }) {
    const dataUrl = await page.evaluate(() => window.area512Emulator.screenPngDataUrl());
    const pngBytes = Buffer.from(dataUrl.split(',')[1], 'base64');

    await fs.mkdir(path.dirname(outputPath), { recursive: true });
    await fs.writeFile(outputPath, pngBytes);

    return `${outputPath}\n`;
  },
  async pixels() {
    return JSON.stringify(await page.evaluate(() => ({
      screenWidth: window.area512Emulator.screenWidth,
      rgbaBase64: window.area512Emulator.screenRgbaBase64(),
    })));
  },
  async serial() {
    return page.evaluate(() => window.area512Emulator.serialOutput());
  },
  async errors() {
    return pageErrors.join('\n');
  },
  async reboot() {
    pageErrors.length = 0;
    await openEmulator();

    return '';
  },
  // The CardputerZero's page runs one app, compiled when the page opens.
  async run({ appName }) {
    emulatorPageUrl = `${EMULATOR_URL}/?app=${encodeURIComponent(appName)}`;

    return commandHandlers.reboot();
  },
};

await openEmulator();

http.createServer(async (request, response) => {
  const chunks = [];

  for await (const chunk of request) {
    chunks.push(chunk);
  }

  try {
    const { command, ...commandArguments } = JSON.parse(Buffer.concat(chunks).toString());
    const handler = commandHandlers[command];

    if (!handler) {
      throw new Error(`unknown command: ${command}`);
    }

    response.end(await handler(commandArguments));
  } catch (error) {
    response.statusCode = 500;
    response.end(`${error.message}\n`);
  }
}).listen(CONTROL_PORT, '127.0.0.1', () => {
  console.log('Area512 emulator browser is ready');
});
