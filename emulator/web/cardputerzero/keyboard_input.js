// Turns browser keys into the bytes area512-zero-app's key_input.c pushes to
// the app's STDIN, and runs the app named by ?app=<name>. emulator.js uses
// boardInput.
'use strict';

const APP_NAME = new URLSearchParams(location.search).get('app');
const ASCII_CONTROL_CHARACTER_MASK = 0x1f;
const APP_STATE_POLL_MILLISECONDS = 200;

// The values of ZeroEmulatorAppState in emulator/cardputerzero/port/emulator_main.c.
const APP_STATE_COMPILING = 0;
const APP_STATE_ENDED = 2;
const APP_STATE_FAILED = 3;

// find_sequence_of_pressed_key in key_input.c, by the names `area512 key` uses.
const KEY_BYTES_BY_NAME = {
  enter: '\r',
  tab: '\t',
  backspace: '\b',
  esc: '\x1b',
  up: '\x1b[A',
  down: '\x1b[B',
  right: '\x1b[C',
  left: '\x1b[D',
  space: ' ',
};

const KEY_NAMES_BY_BROWSER_KEY = {
  Enter: 'enter', Tab: 'tab', Backspace: 'backspace', Escape: 'esc',
  ArrowUp: 'up', ArrowDown: 'down', ArrowRight: 'right', ArrowLeft: 'left',
};

const KEYBOARD_KEY_NAMES_BY_BROWSER_KEY = {
  ArrowUp: 'up', ArrowDown: 'down', ArrowLeft: 'left', ArrowRight: 'right',
  ' ': 'space', Enter: 'return', Escape: 'escape', Tab: 'tab', Backspace: 'backspace',
};

function pushKeyBytes(keyBytes) {
  Module.ccall('area512_zero_emulator_push_key_bytes', null, ['string'], [keyBytes]);
}

function storeIsKeyPressed(keyboardKeyName, isKeyPressed) {
  Module.ccall(
    'area512_zero_emulator_store_is_key_pressed',
    null,
    ['string', 'boolean'],
    [keyboardKeyName, isKeyPressed],
  );
}

function findKeyboardKeyNameOfBrowserKey(event) {
  if (event.key in KEYBOARD_KEY_NAMES_BY_BROWSER_KEY) {
    return KEYBOARD_KEY_NAMES_BY_BROWSER_KEY[event.key];
  }

  return /^[a-zA-Z]$/.test(event.key) ? event.key.toLowerCase() : null;
}

// The byte key_input.c pushes for Ctrl and a letter.
function findControlByteOfLetter(letter) {
  if (!/^[a-zA-Z]$/.test(letter)) {
    return null;
  }

  return String.fromCharCode(letter.toLowerCase().charCodeAt(0) & ASCII_CONTROL_CHARACTER_MASK);
}

// The bytes of a key or of keys held together, as `area512 key` names them:
// `enter`, `up`, `a`, `ctrl+c`.
function findKeyBytesOfKeyNames(keyNames) {
  if (keyNames.length === 2 && keyNames[0] === 'ctrl') {
    return findControlByteOfLetter(keyNames[1]);
  }

  if (keyNames.length !== 1) {
    return null;
  }

  const [keyName] = keyNames;

  if (keyName in KEY_BYTES_BY_NAME) {
    return KEY_BYTES_BY_NAME[keyName];
  }

  return [...keyName].length === 1 ? keyName : null;
}

function findKeyBytesOfBrowserKey(event) {
  if (event.key in KEY_NAMES_BY_BROWSER_KEY) {
    return KEY_BYTES_BY_NAME[KEY_NAMES_BY_BROWSER_KEY[event.key]];
  }

  if (event.ctrlKey) {
    return findControlByteOfLetter(event.key);
  }

  // SDL_TEXTINPUT: a typed character, which event.key holds alone.
  if (!event.altKey && !event.metaKey && [...event.key].length === 1) {
    return event.key;
  }

  return null;
}

function listenForBrowserKeys() {
  const pressedKeyboardKeyNames = new Set();

  canvas.addEventListener('keydown', (event) => {
    const keyboardKeyName = findKeyboardKeyNameOfBrowserKey(event);

    if (keyboardKeyName !== null) {
      pressedKeyboardKeyNames.add(keyboardKeyName);
      storeIsKeyPressed(keyboardKeyName, true);
    }

    const keyBytes = findKeyBytesOfBrowserKey(event);

    if (keyBytes === null) {
      return;
    }

    event.preventDefault();
    pushKeyBytes(keyBytes);
  });

  canvas.addEventListener('keyup', (event) => {
    const keyboardKeyName = findKeyboardKeyNameOfBrowserKey(event);

    if (keyboardKeyName !== null) {
      pressedKeyboardKeyNames.delete(keyboardKeyName);
      storeIsKeyPressed(keyboardKeyName, false);
    }
  });

  canvas.addEventListener('blur', () => {
    for (const keyboardKeyName of pressedKeyboardKeyNames) {
      storeIsKeyPressed(keyboardKeyName, false);
    }

    pressedKeyboardKeyNames.clear();
  });
}

// Once no app is chosen, or the app has ended or stopped, says so and stops
// polling.
function showSettledAppState() {
  const appState = Module._area512_zero_emulator_read_app_state();

  if (APP_NAME === null) {
    statusElement.textContent = 'Choose an app below.';
  } else if (appState === APP_STATE_ENDED) {
    statusElement.textContent = `${APP_NAME} ended. Press Reload to start it again.`;
  } else if (appState === APP_STATE_FAILED) {
    statusElement.textContent = `${APP_NAME} stopped: ${serialLines.at(-1) ?? ''}`;
  } else {
    return;
  }

  clearInterval(appStatePollIntervalId);
}

let appStatePollIntervalId = null;

// The folders of apps/ with a main.rb, as links that run each.
async function showAppLinks() {
  const response = await fetch('/apps.json');
  const appFilePaths = await response.json();
  const appListElement = document.getElementById('apps');

  for (const appFilePath of appFilePaths) {
    const [appName, fileName, ...deeperNames] = appFilePath.split('/');

    if (fileName !== 'main.rb' || deeperNames.length > 0) {
      continue;
    }

    const itemElement = document.createElement('li');
    const linkElement = document.createElement('a');

    linkElement.href = `?app=${encodeURIComponent(appName)}`;
    linkElement.textContent = appName;
    itemElement.append(linkElement);
    appListElement.append(itemElement);
  }
}

showAppLinks();

const boardInput = {
  board: 'cardputerzero',
  moduleSettings: {
    arguments: APP_NAME === null ? [] : [APP_NAME],
    // The app reads its keys from the ring buffer key bytes are pushed to.
    // Without this, a read of stdin would open the browser's prompt().
    stdin: () => null,
    // On the CardputerZero what the app writes to stderr goes to the journal.
    // Here it goes to `area512 errors` as well as to `area512 serial`.
    printErr(text) {
      appendSerialText(text);

      if (APP_NAME !== null) {
        console.error(text);
      }
    },
  },
  isAppFileToLoad: (appFilePath) => APP_NAME !== null && appFilePath.startsWith(`${APP_NAME}/`),
  listenForPageInput() {
    listenForBrowserKeys();
    appStatePollIntervalId = setInterval(showSettledAppState, APP_STATE_POLL_MILLISECONDS);
  },
  // `area512` commands wait for this, so that their keys reach the app and a
  // compile error is already printed.
  isFirmwareReady: () => Module._area512_zero_emulator_read_app_state() !== APP_STATE_COMPILING,
  agentCommands: {
    pressKey(keyNames) {
      const keyBytes = findKeyBytesOfKeyNames(keyNames);

      if (keyBytes === null) {
        return false;
      }

      pushKeyBytes(keyBytes);

      return true;
    },
    typeText(text) {
      pushKeyBytes(text);
    },
  },
};
