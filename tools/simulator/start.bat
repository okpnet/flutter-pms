@echo off
rem 配信を起動して、ブラウザで開く(inputset.yaml を読み込む)。止めるときは、このウィンドウを閉じる。
cd /d "%~dp0"
start "" http://localhost:8780/
node serve.js 8780
