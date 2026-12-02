import { useEffect, useId, useRef } from "react";
import { X } from "lucide-react";
import { useI18n } from "../../../i18n";

const widths = { sm: "max-w-sm", md: "max-w-md", lg: "max-w-lg", xl: "max-w-2xl" };

export default function Dialog({
  title,
  onClose,
  open = true,
  placement,
  size = "lg",
  busy = false,
  closeOnBackdrop = false,
  initialFocusRef,
  centered = false,
  iconClose = false,
  children,
}) {
  const { t } = useI18n();
  const dialogRef = useRef(null);
  const titleId = useId();
  let positionClassName = "m-auto";
  if (placement === "bottom-right") {
    positionClassName = "fixed inset-auto bottom-4 right-4 m-0";
  } else if (centered) {
    positionClassName = "fixed left-1/2 top-1/2 right-auto bottom-auto m-0 -translate-x-1/2 -translate-y-1/2";
  }

  useEffect(() => {
    if (!open) return;
    const dialog = dialogRef.current;
    const previousFocus = document.activeElement;
    dialog.showModal();
    initialFocusRef?.current?.focus();

    return () => {
      if (dialog.open) dialog.close();
      if (previousFocus?.isConnected) previousFocus.focus();
    };
  }, [initialFocusRef, open]);

  useEffect(() => {
    if (!open || !closeOnBackdrop || busy) return;

    const dialog = dialogRef.current;
    const dismissOnBackdrop = (event) => {
      if (event.target === dialog) onClose();
    };

    dialog.addEventListener("click", dismissOnBackdrop);
    return () => dialog.removeEventListener("click", dismissOnBackdrop);
  }, [busy, closeOnBackdrop, onClose, open]);

  function requestClose() {
    if (!busy) onClose();
  }

  return (
    <dialog
      ref={dialogRef}
      aria-labelledby={titleId}
      aria-busy={busy}
      onCancel={(event) => {
        event.preventDefault();
        requestClose();
      }}
      className={`${positionClassName} max-h-[calc(100dvh-2rem)] w-[calc(100%-2rem)] ${widths[size]} overflow-y-auto rounded-xl border border-base-300 bg-base-100 p-0 text-base-content shadow-xl backdrop:bg-black/50`}
    >
      <div className="flex items-center justify-between gap-4 border-b border-base-300 bg-base-200 px-6 py-4">
        <h2 id={titleId} className="min-w-0 break-words font-bold">{title}</h2>
        <button
          type="button"
          onClick={requestClose}
          disabled={busy}
          aria-label={t("auth.close")}
          className="btn btn-sm btn-ghost"
        >
          {iconClose ? <X size={18} aria-hidden="true" /> : t("auth.close")}
        </button>
      </div>
      {children}
    </dialog>
  );
}

export function DialogActions({ children }) {
  return (
    <div className="flex flex-wrap items-center justify-end gap-3 border-t border-base-300 bg-base-200 px-6 py-4">
      {children}
    </div>
  );
}
