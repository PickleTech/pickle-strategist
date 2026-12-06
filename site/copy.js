// Copy buttons: each .command's button copies its <code> text.
document.querySelectorAll(".command").forEach((box) => {
  const button = box.querySelector("button");
  const code = box.querySelector("code");
  if (!button || !code) return;
  button.addEventListener("click", async () => {
    const text = code.textContent.trim();
    try {
      await navigator.clipboard.writeText(text);
    } catch {
      const range = document.createRange();
      range.selectNodeContents(code);
      const selection = window.getSelection();
      selection.removeAllRanges();
      selection.addRange(range);
      document.execCommand("copy");
      selection.removeAllRanges();
    }
    button.textContent = "Copied";
    setTimeout(() => (button.textContent = "Copy"), 1600);
  });
});
