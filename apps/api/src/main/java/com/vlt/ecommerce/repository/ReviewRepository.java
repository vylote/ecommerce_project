package com.vlt.ecommerce.repository;

import java.util.Collection;
import java.util.List;

import com.vlt.ecommerce.domain.Review;
import com.vlt.ecommerce.domain.enumeration.ProductStatus;
import com.vlt.ecommerce.repository.projection.OrderItemReviewState;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface ReviewRepository extends JpaRepository<Review, Long>{
    boolean existsByBuyerIdAndOrderIdAndProductId(Long buyerId, Long orderId, Long productId);

    @Query("""
            SELECT i.id AS itemId,
                   CASE WHEN r.id IS NOT NULL THEN true ELSE false END AS reviewed,
                   CASE WHEN p.id IS NOT NULL AND p.status <> :deletedStatus THEN true ELSE false END AS productAvailable
            FROM OrderItem i
            JOIN i.order o
            LEFT JOIN i.product p
            LEFT JOIN Review r ON r.order = o AND r.product = p AND r.buyer = o.buyer
            WHERE o.id IN :orderIds
            """)
    List<OrderItemReviewState> findOrderItemReviewStates(
            @Param("orderIds") Collection<Long> orderIds,
            @Param("deletedStatus") ProductStatus deletedStatus);

    @Query("SELECT r FROM Review r JOIN FETCH r.buyer WHERE r.product.id = :productId AND "+
        "(:rating IS NULL OR r.rating = :rating)")
    Page<Review> findByProductIdWithBuyer(
        @Param("productId") Long productId, 
        @Param("rating") Integer rating,  
        Pageable pageable
    );
    @Query("SELECT COUNT(r), COALESCE(AVG(r.rating), 0.0) FROM Review r WHERE r.product.id = :productId")
    Object getRatingStatsByProductId(@Param("productId") Long productId);
}
