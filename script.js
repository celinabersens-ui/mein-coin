
const copyBtn = document.querySelector("[data-copy]");
const address = document.querySelector("[data-address]");

copyBtn?.addEventListener("click", async () => {
  const value = address?.textContent?.trim() || "";
  try {
    await navigator.clipboard.writeText(value);
    const original = copyBtn.textContent;
    copyBtn.textContent = "Copied";
    setTimeout(() => copyBtn.textContent = original, 1600);
  } catch {
    copyBtn.textContent = "Copy manually";
  }
});
