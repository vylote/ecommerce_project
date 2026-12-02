package com.vlt.ecommerce.integration.rabbitmq;

import org.springframework.amqp.rabbit.annotation.RabbitListener;
import org.springframework.amqp.rabbit.core.RabbitTemplate;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionPhase;
import org.springframework.transaction.event.TransactionalEventListener;
import org.springframework.transaction.support.TransactionTemplate;


import com.vlt.ecommerce.config.Constants;
import com.vlt.ecommerce.domain.Order;
import com.vlt.ecommerce.domain.OrderItem;
import com.vlt.ecommerce.domain.Payment;
import com.vlt.ecommerce.domain.Payment.PaymentMethod;
import com.vlt.ecommerce.domain.Payment.PaymentStatus;
import com.vlt.ecommerce.domain.enumeration.OrderStatus;
import com.vlt.ecommerce.domain.event.OrderStatusChangedEvent;
import com.vlt.ecommerce.domain.event.ZalopayPaymentCreatedEvent;
import com.vlt.ecommerce.config.properties.OrderProperties;
import com.vlt.ecommerce.repository.OrderRepository;
import com.vlt.ecommerce.repository.ProductRepository;
import com.vlt.ecommerce.repository.SpecificProductRepository;
import com.vlt.ecommerce.service.ZalopayPaymentService;

import lombok.AccessLevel;
import lombok.RequiredArgsConstructor;
import lombok.experimental.FieldDefaults;
import lombok.extern.slf4j.Slf4j;

@Slf4j
@Component
@RequiredArgsConstructor
@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
public class OrderExpirationConsumer {
    OrderRepository orderRepository;
    ProductRepository productRepository;
    SpecificProductRepository specificProductRepository;
    ApplicationEventPublisher eventPublisher;

    OrderProperties orderProperties;
    RabbitTemplate rabbitTemplate;
    TransactionTemplate transactions;
    ZalopayPaymentService zalopayPaymentService;

    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT)
    public void scheduleZalopayExpiration(ZalopayPaymentCreatedEvent event) {
        try {
            scheduleExpirationCheck(event.orderId());
        } catch (RuntimeException exception) {
            log.warn("Không thể lên lịch kiểm tra thanh toán ZaloPay cho đơn #{}", event.orderId(), exception);
        }
    }

    @RabbitListener(queues = Constants.ORDER_CANCEL_QUEUE)
    public void handleExpiredOrder(Long orderId) {
        zalopayPaymentService.reconcilePending(orderId);
        transactions.executeWithoutResult(transaction ->
                orderRepository.findByIdForUpdate(orderId).ifPresent(this::cancelIfExpired));
    }

    private void cancelIfExpired(Order order) {
        Payment payment = order.getPayment();
        if (order.getStatus() != OrderStatus.PENDING || payment == null || payment.getMethod() != PaymentMethod.ZALOPAY) {
            return;
        }

        PaymentStatus status = payment.getStatus();
        if (status != PaymentStatus.PENDING && status != PaymentStatus.FAILED) {
            return;
        }
        if (status == PaymentStatus.PENDING && payment.getGatewayOrderId() != null) {
            // A gateway transaction may still succeed until ZaloPay confirms it has expired.
            scheduleExpirationCheck(order.getId());
            return;
        }

        payment.setStatus(PaymentStatus.FAILED);
        order.setStatus(OrderStatus.CANCELLED);
        for (OrderItem item : order.getItems()) {
            if (item.getSpecificProduct() != null) {
                specificProductRepository.incrementStock(item.getSpecificProduct().getId(), item.getQuantity());
            }
            productRepository.restoreStockAndDecrementSold(item.getProduct().getId(), item.getQuantity());
        }
        orderRepository.save(order);
        eventPublisher.publishEvent(new OrderStatusChangedEvent(this, order.getId()));
        log.info("Đã hủy đơn ZaloPay chưa thanh toán #{} và hoàn kho", order.getId());
    }

    private void scheduleExpirationCheck(Long orderId) {
        int ttlMs = orderProperties.expirationTtlMs();
        rabbitTemplate.convertAndSend(
                Constants.ORDER_DELAY_EXCHANGE,
                Constants.ORDER_DELAY_ROUTING_KEY,
                orderId,
                message -> {
                    message.getMessageProperties().setExpiration(String.valueOf(ttlMs));
                    return message;
                });
    }
}
