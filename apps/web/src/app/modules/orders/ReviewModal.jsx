import Dialog, { DialogActions } from "../../shared/ui/Dialog";
import { useState } from 'react';
import { Star } from 'lucide-react';
import toast from 'react-hot-toast';
import api from '../../config/api';
import ProductImage from '../../shared/components/ProductImage';
import { useI18n } from '../../../i18n';

export default function ReviewModal({ orderId, items, onClose, onSuccess }) {
  const { t } = useI18n();
  const [itemIndex, setItemIndex] = useState(0);
  const [rating, setRating] = useState(5);
  const [comment, setComment] = useState("");
  const [isSubmitting, setIsSubmitting] = useState(false);
  const item = items[itemIndex];

  async function handleSubmit(event) {
    event.preventDefault();
    setIsSubmitting(true);
    try {
      await api.post("/reviews", {
        orderId,
        productId: item.productId,
        rating: rating,
        comment: comment.trim()
      });
      toast.success(t("order.review_success"));
      onSuccess(orderId, item.productId);
      if (itemIndex + 1 < items.length) {
        setItemIndex((index) => index + 1);
        setRating(5);
        setComment("");
      } else {
        onClose();
      }
    } catch (error) {
      toast.error(error.response?.data?.message || t("order.review_error"));
    } finally {
      setIsSubmitting(false);
    }
  }

  return (
    <Dialog title={t("order.review_title")} onClose={onClose} busy={isSubmitting} centered iconClose>
      <form onSubmit={(event) => { void handleSubmit(event); }}>
        <div className="space-y-4 p-5">
          <div className="flex items-center gap-3 rounded-lg border border-base-300 bg-base-200 p-2">
            <div className="size-12 shrink-0 overflow-hidden rounded bg-base-100">
              <ProductImage src={item.productImageUrl} alt="" className="size-full object-cover" />
            </div>
            <p className="min-w-0 flex-1 break-words text-sm font-semibold">{item.productName}</p>
            {items.length > 1 && (
              <span className="shrink-0 text-xs tabular-nums text-base-content/70">
                {itemIndex + 1} / {items.length}
              </span>
            )}
          </div>
          <div className="flex flex-col items-center gap-2">
            <span className="text-sm text-base-content/70">{t("order.review_quality")}</span>
            <div className="flex gap-2">
              {[1, 2, 3, 4, 5].map((star) => (
                <button
                  key={star}
                  type="button"
                  onClick={() => setRating(star)}
                  disabled={isSubmitting}
                  aria-label={`${star}/5`}
                  aria-pressed={rating === star}
                  className="rounded focus-visible:outline focus-visible:outline-2 focus-visible:outline-primary"
                >
                  <Star
                    size={32}
                    className={`${
                      star <= rating ? "fill-primary text-secondary" : "text-gray-300"
                    } transition-colors`}
                  />
                </button>
              ))}
            </div>
            <span className="text-secondary font-medium text-sm">
              {t(`order.review_rating_${rating}`)}
            </span>
          </div>

          {/* Viết nhận xét */}
          <div>
            <label htmlFor="review-comment" className="block text-sm font-medium text-gray-700 mb-2">
              {t("order.review_comment")}
            </label>
            <textarea
              id="review-comment"
              value={comment}
              onChange={(e) => setComment(e.target.value)}
              placeholder={t("order.review_placeholder")}
              disabled={isSubmitting}
              rows="4"
              className="w-full border border-gray-300 rounded-md p-3 focus:ring-primary/30 focus:border-primary outline-none transition-shadow"
              required
            ></textarea>
          </div>
        </div>

        {/* Footer */}
        <DialogActions>
          <button
            type="button"
            onClick={onClose} disabled={isSubmitting}
            className="px-4 py-2 text-sm text-gray-700 bg-white border border-gray-300 rounded-sm hover:bg-gray-50"
          >
            {t("order.review_back")}
          </button>
          <button
            type="submit"
            disabled={isSubmitting}
            className="px-4 py-2 text-sm text-white bg-secondary rounded-sm hover:bg-secondary/90 disabled:opacity-50"
          >
            {t(isSubmitting ? "order.review_submitting" : "order.review_submit")}
          </button>
        </DialogActions>
      </form>
    </Dialog>
  );
}
