package com.vlt.ecommerce.web.rest;

import java.io.IOException;
import java.util.List;

import org.springframework.http.MediaType;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

import com.vlt.ecommerce.service.dto.response.ApiResponse;
import com.vlt.ecommerce.integration.cloudinary.ImageStorageService;
import com.vlt.ecommerce.service.dto.request.CategoryRequest;
import com.vlt.ecommerce.service.dto.request.CreateCategoryRequest;
import com.vlt.ecommerce.service.dto.response.CategoryDetailResponse;
import com.vlt.ecommerce.service.dto.response.CategoryResponse;
import com.vlt.ecommerce.service.CategoryService;

import jakarta.validation.Valid;
import lombok.AccessLevel;
import lombok.RequiredArgsConstructor;
import lombok.experimental.FieldDefaults;

@RestController
@RequestMapping("/categories")
@FieldDefaults(makeFinal = true, level = AccessLevel.PRIVATE)
@RequiredArgsConstructor
public class CategoryController {
    CategoryService categoryService;
    ImageStorageService imageStorageService;

    @PostMapping(value = "/upload-image", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    @PreAuthorize("hasAuthority('CATEGORY_IMAGE_UPLOAD')")
    public ApiResponse<String> uploadCategoryImage(@RequestParam("file") MultipartFile file) throws IOException {
        String url = imageStorageService.uploadFile(file, "categories");
        return ApiResponse.<String>builder()
                .result(url)
                .build();
    }

    @PostMapping
    @PreAuthorize("hasAuthority('CATEGORY_CREATE') and (#request.commissionRate == null or hasAuthority('COMMISSION_CONFIG_WRITE'))")
    public ApiResponse<CategoryResponse> create(@RequestBody @Valid CreateCategoryRequest request) {
        return ApiResponse.<CategoryResponse>builder()
                .result(categoryService.create(request))
                .build();
    }

    @GetMapping("/{id}")
    public ApiResponse<CategoryDetailResponse> getCategoryDetail(@PathVariable Long id) {
        return ApiResponse.<CategoryDetailResponse>builder()
                .result(categoryService.getCategoryDetailWithBreadcrumbs(id))
                .build();
    }

    @GetMapping
    public ApiResponse<List<CategoryResponse>> getAll() {
        return ApiResponse.<List<CategoryResponse>>builder()
                .result(categoryService.getAll())
                .build();
    }

    @GetMapping("/parents")
    public ApiResponse<List<CategoryResponse>> getParentCategories() {
        return ApiResponse.<List<CategoryResponse>>builder()
                .result(categoryService.getParentCategories())
                .build();
    }

    // TODO CATEGORY_UPDATE: Quyền và dữ liệu đầu vào của PUT /categories/{id}.
    @PutMapping("/{id}")
    @PreAuthorize("hasAuthority('CATEGORY_UPDATE')")
    public ApiResponse<CategoryResponse> update(@RequestBody @Valid CategoryRequest request, @PathVariable Long id) {
        return ApiResponse.<CategoryResponse>builder()
                .result(categoryService.update(request, id))
                .build();
    }

    @DeleteMapping("/{id}")
    @PreAuthorize("hasAuthority('CATEGORY_DELETE')")
    public ApiResponse<String> delete(@PathVariable Long id) {
        categoryService.delete(id);
        return ApiResponse.<String>builder()
                .result("Đã xóa danh mục")
                .build();
    }

    @GetMapping("/{id}/childrens")
    public ApiResponse<List<CategoryResponse>> getChildrenCategories(@PathVariable Long id) {
        return ApiResponse.<List<CategoryResponse>>builder()
                .result(categoryService.getChildrenCategories(id))
                .build();
    }
}
