export function canReviewOrderItem(item) {
  return Boolean(item.productId) && !item.reviewed && item.reviewable !== false;
}
