package com.vlt.ecommerce.service.dto.response;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

import com.vlt.ecommerce.service.dto.request.ProductAdviceRequest.Criteria;

public record ProductAdviceResponse(Outcome outcome, Criteria criteria, List<Suggestion> products,
        boolean incompleteSpecifications, CommissionPolicy commissionPolicy, BigDecimal nearestPrice) {

    public record CommissionPolicy(BigDecimal defaultRate, String categoryName, BigDecimal effectiveRate,
            LocalDate effectiveFrom) {
    }

    public enum Outcome {
        ASK_NEEDS, ASK_BUDGET, MATCHES, MISSING_SPECIFICATIONS, NO_MATCH,
        ASK_BUDGET_CONSENT, ABOVE_BUDGET, COMMISSION_POLICY,
        FAQ_LIST_PRODUCT, FAQ_PROCESS_ORDER, FAQ_SALES_OVERVIEW,
        FAQ_PAYMENT_METHODS, FAQ_OPEN_SHOP, FAQ_TRACK_ORDER,
        FAQ_ZALOPAY_INTEGRATION, FAQ_ZALOPAY_CONFIGURATION, FAQ_ZALOPAY_CALLBACK, FAQ_UNSUPPORTED
    }

    public record Suggestion(long productId, String name, Long variantId, String variantName,
            BigDecimal price, String imageUrl, List<Attribute> specifications) {
    }

    public record Attribute(String name, String value) {
    }
}
