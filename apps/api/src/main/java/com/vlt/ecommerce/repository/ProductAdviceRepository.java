package com.vlt.ecommerce.repository;

import java.math.BigDecimal;
import java.util.List;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import com.vlt.ecommerce.service.dto.response.ProductAdviceResponse.Attribute;

@Repository
public class ProductAdviceRepository {

    private static final String CANDIDATES = """
            WITH RECURSIVE category_scope (id) AS (
                SELECT id FROM categories WHERE id = :categoryId AND is_active = 1
                UNION DISTINCT
                SELECT child.id FROM categories child
                JOIN category_scope parent ON child.parent_id = parent.id
                WHERE child.is_active = 1
            ), offers AS (
                SELECT p.id AS product_id, p.name, v.id AS variant_id, v.name AS variant_name,
                       COALESCE(v.price, p.price) AS price, v.image_url, p.average_rating
                FROM products p
                JOIN shops s ON s.id = p.shop_id AND s.is_active = 1
                JOIN categories c ON c.id = p.category_id AND c.is_active = 1
                LEFT JOIN specific_products v
                    ON v.product_id = p.id AND v.is_active = 1 AND v.stock_quantity > 0
                WHERE p.status = 'ACTIVE'
                  AND (:categoryId IS NULL OR c.id IN (SELECT id FROM category_scope))
                  AND (v.id IS NOT NULL OR (p.stock_quantity > 0 AND NOT EXISTS (
                      SELECT 1 FROM specific_products existing WHERE existing.product_id = p.id
                  )))
                  AND (:keyword IS NULL OR LOCATE(:keyword, p.name) > 0
                       OR LOCATE(:keyword, v.sku) > 0)
            ), ranked AS (
                SELECT offers.*, ROW_NUMBER() OVER (
                    PARTITION BY product_id ORDER BY price, variant_id
                ) AS offer_rank
                FROM offers
                WHERE (:maxPrice IS NULL OR price <= :maxPrice)
                  AND (:abovePrice IS NULL OR price > :abovePrice)
            )
            SELECT r.product_id, r.name, r.variant_id, r.variant_name, r.price,
                   COALESCE(NULLIF(r.image_url, ''), (
                       SELECT pi.url FROM product_images pi WHERE pi.product_id = r.product_id
                       ORDER BY pi.is_primary DESC, pi.sort_order, pi.id LIMIT 1
                   )) AS image_url
            FROM ranked r
            WHERE r.offer_rank = 1
            ORDER BY r.price, r.average_rating DESC, r.product_id
            LIMIT 36
            """;

    private static final String ATTRIBUTES = """
            SELECT ps.product_id, st.name, COALESCE(NULLIF(ps.custom_value, ''), sp.name) AS value
            FROM product_specifications ps
            JOIN specifications sp ON sp.id = ps.specification_id
            JOIN specification_types st ON st.id = sp.specification_type_id
            WHERE ps.product_id IN (:productIds)
            ORDER BY ps.product_id, st.id, sp.id
            """;

    private final JdbcClient jdbc;

    public ProductAdviceRepository(JdbcClient jdbc) {
        this.jdbc = jdbc;
    }

    public List<CatalogCategory> findActiveCategories() {
        return jdbc.sql("SELECT id, slug, name FROM categories WHERE is_active = 1 ORDER BY id")
                .query((rs, row) -> new CatalogCategory(rs.getLong("id"), rs.getString("slug"), rs.getString("name")))
                .list();
    }

    public List<Candidate> findCandidates(Long categoryId, String keyword, BigDecimal maxPrice, BigDecimal abovePrice) {
        return jdbc.sql(CANDIDATES)
                .param("categoryId", categoryId)
                .param("keyword", keyword)
                .param("maxPrice", maxPrice)
                .param("abovePrice", abovePrice)
                .query((rs, row) -> new Candidate(rs.getLong("product_id"), rs.getString("name"),
                        rs.getObject("variant_id", Long.class), rs.getString("variant_name"),
                        rs.getBigDecimal("price"), rs.getString("image_url")))
                .list();
    }

    public List<ProductAttribute> findAttributes(List<Long> productIds) {
        return jdbc.sql(ATTRIBUTES).param("productIds", productIds)
                .query((rs, row) -> new ProductAttribute(rs.getLong("product_id"),
                        new Attribute(rs.getString("name"), rs.getString("value"))))
                .list();
    }

    public record CatalogCategory(long id, String slug, String name) {
    }

    public record Candidate(long productId, String name, Long variantId, String variantName,
            BigDecimal price, String imageUrl) {
    }

    public record ProductAttribute(long productId, Attribute attribute) {
    }
}
