import { useCallback, useEffect, useRef, useState } from "react";
import { Link } from "react-router-dom";
import { ChevronRight, RotateCcw, Send } from "lucide-react";
import { useI18n } from "../../../../i18n";
import api from "../../../config/api";
import ProductImage from "../../../shared/components/ProductImage";


function ProductSuggestion({ product, lang, t, aboveBudget, maxPrice }) {
  const priceFormat = new Intl.NumberFormat(lang === "vi" ? "vi-VN" : "en-VN", {
    style: "currency",
    currency: "VND",
  });
  const variant = product.variantId == null ? "" : `?variantId=${product.variantId}`;
  const evidence = (product.specifications ?? []).slice(0, 3);
  const excess = aboveBudget ? Number(product.price) - maxPrice : 0;

  return (
    <Link
      to={`/product/${product.productId}${variant}`}
      className="flex gap-3 rounded-lg border border-base-300 bg-base-100 p-2 text-sm hover:border-primary focus-visible:outline-primary"
    >
      <ProductImage
        src={product.imageUrl}
        alt=""
        className="h-14 w-14 shrink-0 rounded-md bg-base-200 object-contain"
      />
      <div className="min-w-0">
        <p className="break-words font-semibold">{product.name}</p>
        {product.variantName && <p className="text-xs opacity-75">{product.variantName}</p>}
        <p className="font-semibold text-secondary">{priceFormat.format(product.price)}</p>
        {aboveBudget && (
          <p className="text-xs font-medium">
            {excess > 0 ? `${t("advice.over_budget")} ${priceFormat.format(excess)}` : t("advice.at_limit")}
          </p>
        )}
        {evidence.length > 0 && (
          <ul className="text-xs opacity-80">
            {evidence.map(({ name, value }, index) => <li key={`${name}-${index}`}>{name} · {value}</li>)}
          </ul>
        )}
      </div>
    </Link>
  );
}

function CommissionPolicy({ policy, lang, t }) {
  const format = new Intl.NumberFormat(lang === "vi" ? "vi-VN" : "en", {
    style: "percent",
    maximumFractionDigits: 2,
  });

  return (
    <div className="space-y-1.5">
      <p>{t("advice.commission.calculation")}</p>
      <p>{t("advice.commission.default")} <strong>{format.format(policy.defaultRate)}</strong>.</p>
      {policy.effectiveRate != null && (
        <p>
          <strong>{policy.categoryName}</strong> · {format.format(policy.effectiveRate)} ·{" "}
          {t("advice.commission.effective_from")} <time dateTime={policy.effectiveFrom}>{policy.effectiveFrom}</time>
        </p>
      )}
      {policy.categoryName && policy.effectiveRate == null && <p>{t("advice.commission.scoped")}</p>}
    </div>
  );
}

const FAQ_QUESTIONS = {
  BUYER: ["payment_question", "open_shop_question", "track_order_question"],
  SELLER: ["list_product_question", "process_order_question", "sales_question", "calculation_question", "category_question"],
  ADMIN: ["zalopay_integration_question", "zalopay_configuration_question", "zalopay_callback_question", "category_question"],
};

const FAQ_LINKS = {
  FAQ_OPEN_SHOP: { to: "/seller/onboarding", label: "advice.faq.open_shop_link" },
  FAQ_TRACK_ORDER: { to: "/orders", label: "advice.faq.track_order_link" },
};

export default function ProductAdviceChat({
  initialMessage = "", user, faqAudience, inDialog = false, initialFocusRef, onFaqNavigate,
}) {
  const { lang, t } = useI18n();
  const [messages, setMessages] = useState([]);
  const [criteria, setCriteria] = useState(null);
  const [draft, setDraft] = useState("");
  const [retryMessage, setRetryMessage] = useState("");
  const [pending, setPending] = useState(false);
  const [accessDenied, setAccessDenied] = useState(false);
  const requestPending = useRef(false);
  const messagesEnd = useRef(null);
  const ownInput = useRef(null);
  const input = initialFocusRef ?? ownInput;

  const initialized = useRef(false);

  useEffect(() => {
    messagesEnd.current?.scrollIntoView({ block: "nearest" });
  }, [messages, pending, retryMessage, accessDenied]);

  const send = useCallback(async (text, retry = false) => {
    const message = text.trim();
    if (!message || !user || requestPending.current) return;

    requestPending.current = true;
    setPending(true);
    setRetryMessage("");
    setAccessDenied(false);
    if (!retry) {
      setDraft("");
      setMessages((previous) => [...previous, { message }]);
    }
    try {
      const response = await api.post("/storefront/product-advice", { message, criteria, faqAudience });
      const advice = response.data.result;
      setCriteria(advice.criteria);
      setMessages((previous) => [...previous, { advice }]);
    } catch (error) {
      if (error.response?.status === 403) {
        setAccessDenied(true);
      } else {
        setRetryMessage(message);
      }
    } finally {
      requestPending.current = false;
      setPending(false);
      input.current?.focus();
    }
  }, [criteria, faqAudience, input, user]);

  useEffect(() => {
    if (initialized.current) return;
    initialized.current = true;
    if (user && initialMessage.trim()) void send(initialMessage);
  }, [initialMessage, send, user]);

  const reset = () => {
    setMessages([]);
    setCriteria(null);
    setRetryMessage("");
    setAccessDenied(false);
    setDraft("");
    input.current?.focus();
  };

  const lastAdvice = messages.at(-1)?.advice;
  const faqKey = faqAudience ? `advice.faq.${faqAudience.toLowerCase()}` : null;
  const faqQuestions = FAQ_QUESTIONS[faqAudience] ?? [];
  const priceFormat = new Intl.NumberFormat(lang === "vi" ? "vi-VN" : "en-VN", {
    style: "currency",
    currency: "VND",
  });
  const canAdjustBudget = ["ASK_BUDGET_CONSENT", "NO_MATCH", "ABOVE_BUDGET"].includes(lastAdvice?.outcome)
    && lastAdvice.criteria.maxPrice != null;
  const isAwaitingBudget = lastAdvice?.outcome === "ASK_BUDGET_CONSENT";
  const askConnection = (advice) => advice?.outcome === "MATCHES" && !advice.criteria.connection
    && advice.products.some((product) => product.specifications.some(
      ({ name }) => /kết nối|connection|connectivity/i.test(name)
    ));

  const Container = inDialog ? "div" : "main";
  return (
    <Container className={inDialog ? "w-full" : "mx-auto max-w-3xl px-3 py-5 sm:px-6"}>
      <section
        id="product-advice-panel"
        aria-labelledby={inDialog ? undefined : "product-advice-title"}
        className={inDialog
          ? "flex h-[min(29rem,calc(100dvh-7rem))] flex-col overflow-hidden bg-base-100"
          : "flex max-h-[min(44rem,calc(100dvh-10rem))] min-h-64 flex-col overflow-hidden rounded-xl border border-base-300 bg-base-100"}
      >
        {!inDialog && (
          <header className="flex items-center justify-between gap-2 border-b border-base-300 bg-base-200 px-3 py-2">
            <h2 id="product-advice-title" className="font-bold">{t("advice.title")}</h2>
            <div className="flex gap-1">
              {messages.length > 0 && (
                <button type="button" className="btn btn-ghost btn-square btn-sm" onClick={reset}
                  disabled={pending} aria-label={t("advice.reset")} title={t("advice.reset")}>
                  <RotateCcw size={16} aria-hidden="true" />
                </button>
              )}
              <Link to={initialMessage ? `/search?keyword=${encodeURIComponent(initialMessage)}` : "/"}
                className="btn btn-ghost btn-sm">{t("nav.search_button")}</Link>
            </div>
          </header>
        )}

        <div role="log" aria-live="polite" className={`min-h-0 flex-1 space-y-3 overflow-y-auto p-3 text-sm ${inDialog ? "bg-base-200/50" : ""}`}>
          <p className={inDialog ? "w-fit max-w-[95%] rounded-lg bg-base-100 px-3 py-2" : undefined}>
            {t(faqKey ? `${faqKey}.intro` : "advice.intro")}
          </p>
          {faqQuestions.length > 0 && user && messages.length === 0 && (
            <div className="overflow-hidden rounded-lg border border-base-300 bg-base-100">
              <p className="px-3 py-2 font-semibold">{t("advice.faq.suggestions")}</p>
              {faqQuestions.map((key) => (
                <button key={key} type="button"
                  className="flex w-full items-center justify-between gap-2 border-t border-base-300 px-3 py-2.5 text-left hover:bg-base-200 focus-visible:outline-primary"
                  onClick={() => void send(t(`advice.faq.${key}`))}>
                  {t(`advice.faq.${key}`)}
                  <ChevronRight size={16} className="shrink-0 opacity-65" aria-hidden="true" />
                </button>
              ))}
            </div>
          )}
          {!user && <Link className="btn btn-primary btn-sm" to="/login">{t("advice.login")}</Link>}
          {messages.map(({ message, advice }, index) => (
            <div key={index}>
              {message ? (
                <p className="ml-auto w-fit max-w-[90%] whitespace-pre-wrap break-words rounded-lg bg-primary/10 px-3 py-2">
                  {message}
                </p>
              ) : advice.commissionPolicy ? (
                <CommissionPolicy policy={advice.commissionPolicy} lang={lang} t={t} />
              ) : (
                <div className="space-y-2">
                  <p>{t(advice.outcome === "MISSING_SPECIFICATIONS"
                    && advice.criteria.microphoneRequired && !advice.criteria.connection
                    ? "advice.missing_mic"
                    : (faqKey && advice.outcome === "FAQ_UNSUPPORTED"
                      ? `${faqKey}.unsupported`
                      : `advice.outcome.${advice.outcome}`))}</p>
                  {advice.outcome === "FAQ_PAYMENT_METHODS" && import.meta.env.DEV && (
                    <p>{t("advice.faq.zalopay_sandbox")}</p>
                  )}
                  {FAQ_LINKS[advice.outcome] && (
                    <Link className="link link-primary" to={FAQ_LINKS[advice.outcome].to} onClick={onFaqNavigate}>
                      {t(FAQ_LINKS[advice.outcome].label)}
                    </Link>
                  )}
                  {advice.outcome === "MATCHES" && advice.criteria.maxPrice != null && (
                    <p className="text-xs opacity-80">{t(advice.criteria.exclusivePrice ? "advice.budget_under" : "advice.budget_up_to")}{" "}
                      {priceFormat.format(advice.criteria.maxPrice)}</p>
                  )}
                  {advice.nearestPrice != null && (
                    <p className="text-sm">{t("advice.nearest_price")}{" "}
                      <strong>{priceFormat.format(advice.nearestPrice)}</strong>.</p>
                  )}
                  {advice.incompleteSpecifications && advice.outcome !== "MISSING_SPECIFICATIONS" && (
                    <p className="text-xs opacity-80">{t("advice.some_specs_missing")}</p>
                  )}
                  {advice.products.map((product) => (
                    <ProductSuggestion
                      key={product.productId} product={product} lang={lang} t={t}
                      aboveBudget={advice.outcome === "ABOVE_BUDGET"}
                      maxPrice={advice.criteria.maxPrice}
                    />
                  ))}
                  {askConnection(advice) && (
                    <p>{t("advice.ask_connection")}</p>
                  )}
                </div>
              )}
            </div>
          ))}
          {pending && <p>{t("advice.loading")}</p>}
          {accessDenied && <p role="alert">{t("advice.faq.restricted")}</p>}
          {retryMessage && (
            <div className="flex flex-wrap items-center gap-2" role="alert">
              <span>{t("advice.error")}</span>
              <button type="button" className="btn btn-outline btn-xs" onClick={() => void send(retryMessage, true)}>
                {t("advice.retry")}
              </button>
            </div>
          )}
          <div ref={messagesEnd} />
        </div>

        {user && (
          <div className="space-y-2 border-t border-base-300 p-3">
            {isAwaitingBudget && !pending && !retryMessage && (
              <div className="flex flex-wrap gap-2">
                <button type="button" className="btn btn-outline btn-primary btn-xs" onClick={() => void send(t("advice.yes"))}>
                  {t("advice.view_alternatives")}
                </button>
                <button type="button" className="btn btn-ghost btn-xs" onClick={() => void send(t("advice.no"))}>
                  {t("advice.no")}
                </button>
              </div>
            )}
            {canAdjustBudget && !pending && !retryMessage && (
              <button type="button" className="btn btn-ghost btn-xs" onClick={() => {
                setDraft(`${t("advice.budget_prefix")} `);
                input.current?.focus();
              }}>
                {t("advice.change_budget")}
              </button>
            )}
            {askConnection(lastAdvice) && !pending && !retryMessage && (
              <div className="flex flex-wrap gap-2">
                {["wired", "wireless"].map((connection) => (
                  <button key={connection} type="button" className="btn btn-outline btn-primary btn-xs"
                    onClick={() => void send(t(`advice.${connection}`))}>
                    {t(`advice.${connection}`)}
                  </button>
                ))}
              </div>
            )}
            <form className="flex gap-2" onSubmit={(event) => {
              event.preventDefault();
              void send(draft);
            }}>
              <input ref={input} className="input input-bordered input-sm min-w-0 flex-1" maxLength={500}
                value={draft} onChange={(event) => setDraft(event.target.value)}
                placeholder={t("advice.placeholder")} aria-label={t("advice.placeholder")} />
              {inDialog && messages.length > 0 && (
                <button type="button" className="btn btn-ghost btn-square btn-sm" disabled={pending}
                  onClick={reset} aria-label={t("advice.reset")} title={t("advice.reset")}>
                  <RotateCcw size={16} aria-hidden="true" />
                </button>
              )}
              <button type="submit" className="btn btn-primary btn-square btn-sm"
                disabled={pending || !draft.trim()} aria-label={t("advice.send")} title={t("advice.send")}>
                <Send size={16} aria-hidden="true" />
              </button>
            </form>
          </div>
        )}
      </section>
    </Container>
  );
}
