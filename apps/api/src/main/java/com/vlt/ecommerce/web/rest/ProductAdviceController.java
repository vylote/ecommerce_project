package com.vlt.ecommerce.web.rest;

import jakarta.validation.Valid;

import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.vlt.ecommerce.service.dto.request.ProductAdviceRequest;
import com.vlt.ecommerce.service.dto.response.ApiResponse;
import com.vlt.ecommerce.service.dto.response.ProductAdviceResponse;
import com.vlt.ecommerce.service.impl.ProductAdviceService;

@RestController
@RequestMapping("/storefront/product-advice")
public class ProductAdviceController {

    private final ProductAdviceService service;

    public ProductAdviceController(ProductAdviceService service) {
        this.service = service;
    }

    @PostMapping
    @PreAuthorize("isAuthenticated()")
    public ApiResponse<ProductAdviceResponse> advise(@Valid @RequestBody ProductAdviceRequest request) {
        return ApiResponse.<ProductAdviceResponse>builder().result(service.advise(request)).build();
    }
}
