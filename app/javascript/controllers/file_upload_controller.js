import { Controller } from "@hotwired/stimulus";

// Connects to data-controller="file-upload"
export default class extends Controller {
  static targets = ["fileList"];

  // 選択済みファイルの保持
  files = [];

  // ファイルごとのプレビュー用Blob URLの保持
  fileUrls = new Map();

  // ドラッグ&ドロップの処理
  // ドラッグオーバー時の処理
  dragOver(event) {
    // ブラウザの標準動作をキャンセル
    event.preventDefault();

    const dropArea = this.element.querySelector(".file-drop-area");
    
    // ドロップ領域の枠線の切替
    dropArea.classList.add("border-primary");
    dropArea.classList.remove("border-secondary");
  }

  // ドラッグリーブ時の処理
  dragLeave(event) {
    // ブラウザの標準動作をキャンセル
    event.preventDefault();

    const dropArea = this.element.querySelector(".file-drop-area");

    // ドロップ領域の枠線の切替
    dropArea.classList.remove("border-primary");
    dropArea.classList.add("border-secondary");
  }

  // ドロップ時の処理
  drop(event) {
    // ブラウザの標準動作をキャンセル
    event.preventDefault();

    const dropArea = this.element.querySelector(".file-drop-area");

    // ドロップ領域の枠線の切替
    dropArea.classList.remove("border-primary");
    dropArea.classList.add("border-secondary");

    const newFiles = Array.from(event.dataTransfer.files);

    // 既存のファイル一覧に新しいファイルを追加
    this.files = [...this.files, ...newFiles];

    const input = this.element.querySelector('input[type="file"]');
    const dataTransfer = new DataTransfer();

    // 選択済みファイルをdataTransferに格納
    this.files.forEach((file) => {
      dataTransfer.items.add(file);
    });

    // ファイルの添付
    input.files = dataTransfer.files;

    // ファイル一覧を画面表示
    this.displayFiles(this.files);
  }

  // ファイルの画面表示
  displayFiles(files) {
    // ファイル一覧の表示を初期化
    this.fileListTarget.innerHTML = "";

    files.forEach((file, index) => {
      // 同一FileオブジェクトのBlob URLの重複生成を防止
      if (!this.fileUrls.has(file)) {
        this.fileUrls.set(file, URL.createObjectURL(file));
      }

      // ファイル名とプレビューリンクの生成
      const fileName = document.createElement("a");      
      fileName.textContent = file.name;
      fileName.href = this.fileUrls.get(file);
      fileName.target = "_blank";
      fileName.rel = "noopener noreferrer";
      fileName.classList.add("file-name");

      // 削除ボタンの設定
      const deleteButton = document.createElement("button");
      deleteButton.type = "button";
      deleteButton.classList.add("btn", "btn-sm", "btn-outline-danger");
      deleteButton.setAttribute("aria-label", "添付ファイルを削除");
      deleteButton.dataset.action = "click->file-upload#remove";
      deleteButton.dataset.index = index;

      // アイコンの設定
      const icon = document.createElement("i");
      icon.classList.add("bi", "bi-trash");
      icon.setAttribute("aria-hidden", "true");
      deleteButton.appendChild(icon);

      // ファイルごとの表示要素を生成
      const fileItem = document.createElement("p");
      fileItem.classList.add(
        "d-inline-flex",
        "align-items-center",
        "me-3",
        "mb-2",
      );

      // 表示要素にリンクと削除ボタンを追加
      fileItem.appendChild(fileName);
      fileItem.appendChild(deleteButton);

      // ファイル一覧に表示要素を追加
      this.fileListTarget.appendChild(fileItem);
    });
  }

  // ファイル選択時の処理
  select(event) {
    const newFiles = Array.from(event.target.files);

    // 既存のファイル一覧に新しいファイルを追加
    this.files = [...this.files, ...newFiles];

    const input = this.element.querySelector('input[type="file"]');
    const dataTransfer = new DataTransfer();

    // 選択済みファイルをdataTransferに格納
    this.files.forEach((file) => {
      dataTransfer.items.add(file);
    });

    // ファイルの添付
    input.files = dataTransfer.files;

    // ファイル一覧を画面表示
    this.displayFiles(this.files);
  }

  // ファイル削除時の処理
  remove(event) {
    const index = Number(event.currentTarget.dataset.index);

    // 指定されたファイルを配列から削除
    this.files.splice(index, 1);

    const input = this.element.querySelector('input[type="file"]');
    const dataTransfer = new DataTransfer();

    // 削除後のファイル一覧をDataTransferに再格納
    this.files.forEach((file) => {
      dataTransfer.items.add(file);
    });

    // ファイル入力欄に選択済みファイルを反映
    input.files = dataTransfer.files;

    // ファイル一覧を画面表示
    this.displayFiles(this.files);
  }
}
