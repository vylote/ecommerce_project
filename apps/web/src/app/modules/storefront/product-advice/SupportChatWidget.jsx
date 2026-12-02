import { useRef, useState } from "react";
import { useLocation } from "react-router-dom";
import { MessageCircle } from "lucide-react";
import { useI18n } from "../../../../i18n";
import Dialog from "../../../shared/ui/Dialog";
import ProductAdviceChat from "./ProductAdviceChat";

const BUYER_PATH = /^(?:\/$|\/(?:category|daily-discovery|product|search|shop|cart|checkout|orders|profile|payment)(?:\/|$)|\/seller\/onboarding$)/;

export default function SupportChatWidget({ user, audience }) {
  const { t } = useI18n();
  const { pathname } = useLocation();
  const [open, setOpen] = useState(false);
  const input = useRef(null);

  if (audience === "BUYER" && !BUYER_PATH.test(pathname)) return null;

  return (
    <>
      <button type="button" className="btn btn-primary btn-sm fixed bottom-4 right-4 z-40 gap-2"
        aria-haspopup="dialog" aria-expanded={open} onClick={() => setOpen(true)}>
        <MessageCircle size={18} aria-hidden="true" />
        {t("advice.faq.title")}
      </button>

      <Dialog
        open={open}
        onClose={() => setOpen(false)}
        initialFocusRef={input}
        placement="bottom-right"
        size="md"
        closeOnBackdrop
        iconClose
        title={
          <span className="flex items-center gap-2.5">
            <span className="grid h-8 w-8 place-items-center rounded-full bg-primary/10 text-secondary">
              <MessageCircle size={18} aria-hidden="true" />
            </span>
            {t("advice.faq.title")}
          </span>
        }
      >
        <ProductAdviceChat user={user} faqAudience={audience} inDialog initialFocusRef={input}
          onFaqNavigate={() => setOpen(false)} />
      </Dialog>
    </>
  );
}
