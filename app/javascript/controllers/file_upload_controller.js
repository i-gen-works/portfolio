import { Controller } from "@hotwired/stimulus";

// Connects to data-controller="file-upload"
export default class extends Controller {
  static targets = ["fileList"];
  files = [];
  fileUrls = new Map();

  displayFiles(files) {
    this.fileListTarget.innerHTML = "";

    files.forEach((file, index) => {
      if (!this.fileUrls.has(file)) {
        this.fileUrls.set(file, URL.createObjectURL(file));
      }

      const fileName = document.createElement("a");
      fileName.textContent = file.name;
      fileName.href = this.fileUrls.get(file);
      fileName.target = "_blank";
      fileName.rel = "noopener noreferrer";
      fileName.classList.add("file-name");

      const deleteButton = document.createElement("button");
      deleteButton.type = "button";
      deleteButton.classList.add("btn", "btn-sm", "btn-outline-danger");
      deleteButton.setAttribute("aria-label", "添付ファイルを削除");
      deleteButton.dataset.action = "click->file-upload#remove";
      deleteButton.dataset.index = index;

      const icon = document.createElement("i");
      icon.classList.add("bi", "bi-trash");
      icon.setAttribute("aria-hidden", "true");
      deleteButton.appendChild(icon);

      const fileItem = document.createElement("p");
      fileItem.classList.add(
        "d-inline-flex",
        "align-items-center",
        "me-3",
        "mb-2",
      );
      fileItem.appendChild(fileName);
      fileItem.appendChild(deleteButton);

      this.fileListTarget.appendChild(fileItem);
    });
  }

  select(event) {
    const newFiles = Array.from(event.target.files);

    this.files = [...this.files, ...newFiles];

    const input = this.element.querySelector('input[type="file"]');
    const dataTransfer = new DataTransfer();

    this.files.forEach((file) => {
      dataTransfer.items.add(file);
    });

    input.files = dataTransfer.files;

    this.displayFiles(this.files);
  }

  remove(event) {
    const index = Number(event.currentTarget.dataset.index);

    this.files.splice(index, 1);

    const input = this.element.querySelector('input[type="file"]');
    const dataTransfer = new DataTransfer();

    this.files.forEach((file) => {
      dataTransfer.items.add(file);
    });

    input.files = dataTransfer.files;

    this.displayFiles(this.files);
  }

  dragOver(event) {
    event.preventDefault();

    const dropArea = this.element.querySelector(".file-drop-area");
    dropArea.classList.add("border-primary");
    dropArea.classList.remove("border-secondary");
  }

  dragLeave(event) {
    event.preventDefault();

    const dropArea = this.element.querySelector(".file-drop-area");
    dropArea.classList.remove("border-primary");
    dropArea.classList.add("border-secondary");
  }

  drop(event) {
    event.preventDefault();

    const dropArea = this.element.querySelector(".file-drop-area");
    dropArea.classList.remove("border-primary");
    dropArea.classList.add("border-secondary");

    const newFiles = Array.from(event.dataTransfer.files);

    this.files = [...this.files, ...newFiles];

    const input = this.element.querySelector('input[type="file"]');
    const dataTransfer = new DataTransfer();

    this.files.forEach((file) => {
      dataTransfer.items.add(file);
    });

    input.files = dataTransfer.files;

    this.displayFiles(this.files);
  }
}
