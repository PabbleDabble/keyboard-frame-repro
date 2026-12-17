#!/bin/sh
# Test only: moves the Capacitor web view 32pt down so the keyboardHeight bug shows on any iPad, full screen,
# without windowed mode. Run after `npx cap add ios`. macOS only (BSD sed).
set -e
cd "$(dirname "$0")/.."

APPDELEGATE=ios/App/App/AppDelegate.swift
STORYBOARD=ios/App/App/Base.lproj/Main.storyboard

if grep -q OffsetBridgeViewController "$APPDELEGATE"; then
  echo "already applied"
  exit 0
fi

if ! grep -q 'customClass="CAPBridgeViewController" customModule="Capacitor"' "$STORYBOARD"; then
  echo "CAPBridgeViewController entry not found in $STORYBOARD, nothing changed"
  exit 1
fi

cat >> "$APPDELEGATE" <<'EOF'

// Added by scripts/offset-webview.sh (test only)
class OffsetBridgeViewController: CAPBridgeViewController {
    private let offset: CGFloat = 32
    private var inner: UIView?

    override func viewDidLoad() {
        super.viewDidLoad()
        // CAPBridgeViewController uses the web view as its root view; wrap it in a container so it can sit below
        // the top edge, the same way iPadOS window controls push it down
        guard let webView = view else {
            return
        }
        let container = UIView(frame: webView.frame)
        container.backgroundColor = .systemGray4
        view = container
        container.addSubview(webView)
        inner = webView
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        inner?.frame = CGRect(x: 0, y: offset, width: view.bounds.width, height: view.bounds.height - offset)
    }
}
EOF

sed -i '' 's/customClass="CAPBridgeViewController" customModule="Capacitor"/customClass="OffsetBridgeViewController" customModule="App" customModuleProvider="target"/' "$STORYBOARD"
# Capacitor 8's SceneDelegate creates the bridge view controller in code, so the storyboard alone is not enough
sed -i '' 's/rootViewController = CAPBridgeViewController()/rootViewController = OffsetBridgeViewController()/' ios/App/App/SceneDelegate.swift

echo "offset web view applied (32pt)"
