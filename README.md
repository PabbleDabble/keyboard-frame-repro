# @capacitor/keyboard iPad keyboardHeight repro

Minimal reproduction for https://github.com/ionic-team/capacitor-keyboard/issues/99

Plain Capacitor app (no framework), `@capacitor/core` / `@capacitor/ios` 8.6.3, stock `@capacitor/keyboard` 8.0.6, `resize: "none"`.

## Problem

On iPad, `keyboardWillShow` / `keyboardDidShow` report a `keyboardHeight` that is too large by the web view's top offset (the y origin of the web view's frame in its superview, e.g. 32 when iPadOS window controls push the web view down).

In `ios/Sources/KeyboardPlugin/Keyboard.m` (`onKeyboardWillShow` and `onKeyboardDidShow`):

```objc
CGRect webViewAbsolute = [self.webView convertRect:self.webView.frame toCoordinateSpace:self.webView.window.screen.coordinateSpace];
```

`frame` is in the superview's coordinate space, but it is converted from the web view's own coordinate space, so the web view's origin gets added twice. Converting `self.webView.bounds` instead gives the web view's real position on screen and the reported height matches the keyboard.

## Steps

Verified on an iPad 9th gen, iPadOS 26.6.

1. `npm install`
2. `npx cap add ios`
3. `sh scripts/offset-webview.sh` (macOS). Test only: swaps in a bridge view controller that places the web view 32pt below the top of the window (grey band). Any web view frame with origin y > 0 shows the bug; in real apps that comes from iPadOS 26 windowed mode (window controls) or a native header above the web view
4. `npx cap open ios` and run on an iPad, full screen
5. Use the docked on-screen keyboard (simulator: I/O > Keyboard > uncheck Connect Hardware Keyboard)
6. Tap the input

## Expected

The red bar (height = reported `keyboardHeight`, anchored to the bottom of the page) is completely hidden behind the keyboard.

## Actual

A red strip shows above the keyboard. Its height is the web view's top offset, i.e. how much `keyboardHeight` is too large. iPad 9th gen, iPadOS 26.6, 32pt offset: `keyboardWillShow` / `keyboardDidShow` report 352, real overlap 320, a 32px red strip shows.

## Fix check

In `node_modules/@capacitor/keyboard/ios/Sources/KeyboardPlugin/Keyboard.m`, change `self.webView.frame` to `self.webView.bounds` in both `convertRect` calls, rebuild, and repeat the steps: the reported height is 320 and the red strip is gone.
