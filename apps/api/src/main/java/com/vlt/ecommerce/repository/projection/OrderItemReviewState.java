package com.vlt.ecommerce.repository.projection;

public interface OrderItemReviewState {
    Long getItemId();
    boolean getReviewed();
    boolean getProductAvailable();
}
