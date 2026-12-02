package com.vlt.ecommerce.service.dto.request;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Positive;
import jakarta.validation.constraints.Size;

public record ProductAdviceRequest(
        @NotBlank @Size(max = 500) String message,
        @Valid Criteria criteria,
        boolean commissionFaq,
        FaqAudience faqAudience) {

    public record Criteria(
            @Positive Long categoryId,
            @Positive Long maxPrice,
            boolean exclusivePrice,
            @Size(max = 80) String keyword,
            Connection connection,
            boolean microphoneRequired,
            boolean awaitingBudgetConsent) {

        public static final Criteria EMPTY = new Criteria(null, null, false, null, null, false, false);

        public Criteria withBudgetConsentPending(boolean pending) {
            return new Criteria(categoryId, maxPrice, exclusivePrice, keyword, connection, microphoneRequired, pending);
        }
    }

    public enum FaqAudience {
        BUYER, SELLER, ADMIN
    }

    public enum Connection {
        WIRED, WIRELESS
    }
}
