package com.vlt.ecommerce.service.mapper;

import java.util.List;

import org.mapstruct.Mapper;
import org.mapstruct.Mapping;
import org.mapstruct.MappingTarget;
import org.mapstruct.Named;

import com.vlt.ecommerce.domain.Category;
import com.vlt.ecommerce.service.dto.request.CategoryRequest;
import com.vlt.ecommerce.service.dto.response.CategoryDetailResponse;
import com.vlt.ecommerce.service.dto.response.CategoryResponse;

@Mapper(componentModel = "spring")
public interface CategoryMapper {
    @Mapping(source = "parent.id", target = "parentId")
    @Mapping(source = "parent.name", target = "parentName")
    @Mapping(target = "productCount", expression = "java(category.getProducts() != null ? category.getProducts().size() : 0)")
    CategoryResponse toCategoryResponse(Category category);

    default CategoryDetailResponse toCategoryDetailResponse(Category category, List<Category> parentChain) {
        return CategoryDetailResponse.builder()
                .id(category.getId())
                .name(category.getName())
                .slug(category.getSlug())
                .imageUrl(category.getImageUrl())
                .isActive(category.getIsActive())
                .breadcrumbs(toCategoriesResponse(parentChain))
                .build();
    }

    @Mapping(target = "id", ignore = true)
    @Mapping(target = "parent", source = "parentId", qualifiedByName = "idToCategory")
    @Mapping(target = "children", ignore = true)
    @Mapping(target = "isActive", ignore = true)
    @Mapping(target = "products", ignore = true)
    @Mapping(target = "configs", ignore = true)
    @Mapping(target = "version", ignore = true)
    @Mapping(target = "shops", ignore = true)
    @Mapping(target = "specificationTypes", ignore = true)
    Category toCategory(CategoryRequest request);

    List<CategoryResponse> toCategoriesResponse(List<Category> categories);
    
    @Mapping(target = "id", ignore = true)
    @Mapping(target = "parent", source = "parentId", qualifiedByName = "idToCategory")
    @Mapping(target = "children", ignore = true)
    @Mapping(target = "isActive", ignore = true)
    @Mapping(target = "products", ignore = true)
    @Mapping(target = "configs", ignore = true)
    @Mapping(target = "version", ignore = true)
    @Mapping(target = "shops", ignore = true)
    @Mapping(target = "specificationTypes", ignore = true)
    // TODO CATEGORY_UPDATE: Ánh xạ các trường chỉnh sửa vào entity hiện có.
    void updateCategoryFromRequest(CategoryRequest request, @MappingTarget Category category);

    @Named("idToCategory")
    default Category idToCategory(Long id) {
        if (id == null) {
            return null;
        }
        // Chỉ cần tạo đối tượng có ID, Hibernate sẽ tự hiểu đây là khóa ngoại
        // Giúp tiết kiệm 1 câu lệnh SELECT thừa xuống Database!
        Category category = new Category();
        category.setId(id);
        return category;
    }
    
} 
