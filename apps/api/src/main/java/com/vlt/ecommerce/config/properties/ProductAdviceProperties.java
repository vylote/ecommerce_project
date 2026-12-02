package com.vlt.ecommerce.config.properties;

import org.springframework.boot.context.properties.ConfigurationProperties;

@ConfigurationProperties("app.product-advice")
public record ProductAdviceProperties(String geminiApiKey, String geminiModel) {
}
