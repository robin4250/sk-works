# Web message-box save176

Web save uses a local Blob download instead of waiting for the Web Share API, which remained unresolved in the connected WebKit browser. The same authenticated exact-message revision checks run before handoff. Object URLs are local, never logged or sent to another service, and released after the browser can consume the download. Original attachment names and MIME types are retained.

The conditional native implementation returns false so native share/save UI remains in use. The existing web1.1.1 package is pinned directly; no dependency version was upgraded. This is a Web-only fix on top of native175. Distribution and live downloaded-file verification are recorded separately.
