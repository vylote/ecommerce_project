package com.vlt.ecommerce.service.impl;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.text.Normalizer;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.function.Function;
import java.util.regex.Pattern;
import java.util.stream.Collectors;
import java.util.stream.Stream;

import org.springframework.security.access.AccessDeniedException;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;

import com.vlt.ecommerce.config.Constants;
import com.vlt.ecommerce.integration.gemini.GeminiProductAdviceClient;
import com.vlt.ecommerce.integration.gemini.GeminiProductAdviceClient.Evidence;
import com.vlt.ecommerce.integration.gemini.GeminiProductAdviceClient.Intent;
import com.vlt.ecommerce.repository.ProductAdviceRepository;
import com.vlt.ecommerce.repository.ProductAdviceRepository.Candidate;
import com.vlt.ecommerce.repository.ProductAdviceRepository.CatalogCategory;
import com.vlt.ecommerce.repository.ProductAdviceRepository.ProductAttribute;
import com.vlt.ecommerce.security.CurrentUserProvider;
import com.vlt.ecommerce.service.CommissionService;
import com.vlt.ecommerce.service.dto.request.ProductAdviceRequest;
import com.vlt.ecommerce.service.dto.request.ProductAdviceRequest.Connection;
import com.vlt.ecommerce.service.dto.request.ProductAdviceRequest.Criteria;
import com.vlt.ecommerce.service.dto.request.ProductAdviceRequest.FaqAudience;
import com.vlt.ecommerce.service.dto.response.CommissionConfigResponse;
import com.vlt.ecommerce.service.dto.response.ProductAdviceResponse;
import com.vlt.ecommerce.service.dto.response.ProductAdviceResponse.Attribute;
import com.vlt.ecommerce.service.dto.response.ProductAdviceResponse.CommissionPolicy;
import com.vlt.ecommerce.service.dto.response.ProductAdviceResponse.Outcome;
import com.vlt.ecommerce.service.dto.response.ProductAdviceResponse.Suggestion;

@Service
public class ProductAdviceService {

    private static final int SUGGESTION_LIMIT = 3;
    private static final BigDecimal PRICE_STEP = new BigDecimal("0.01");
    private static final long MAX_BUDGET = 1_000_000_000L;
    private static final Pattern BUDGET = Pattern.compile(
            "\\b([0-9]+(?:[.,][0-9]+)*)(?:\\s*(trieu|nghin|ngan|million|thousand|k|m|tr|vnd|dong|d))?\\b");
    private static final Pattern MODEL = Pattern.compile("\\b[a-z][a-z0-9-]*[0-9][a-z0-9-]*\\b");
    private static final Pattern BRAND = Pattern.compile("\\b(sony|bose|jbl|logitech|sennheiser|anker|apple|samsung|dell|canon|nikon|asus|acer|lenovo)\\b");
    private static final Pattern PRIVATE_TEXT = Pattern.compile(
            "(?i)[a-z0-9._%+\\-]+@[a-z0-9.\\-]+\\.[a-z]{2,}|(?<!\\w)(?:\\+84|0)[ .-]?[0-9](?:[ .-]?[0-9]){8,9}(?!\\w)");
    private static final Pattern MICROPHONE_ATTRIBUTE = Pattern.compile("^(mic|micro|microphone)(?: .*)?$");
    private static final Pattern CONNECTION_ATTRIBUTE = Pattern.compile("^(ket noi|connection|connectivity)(?: .*)?$");
    private static final Pattern BUDGET_CONTEXT = Pattern.compile(
            "\\b(ngan sach|toi da|duoi|tam|khoang|trieu|nghin|ngan|budget|under|up to|below)\\b");
    private static final Pattern EXCLUSIVE_BUDGET = Pattern.compile("\\b(duoi|under|below|less than)\\b");
    private static final Set<String> AFFIRMATIVE = Set.of(
            "co", "co cho xem", "dong y", "duoc", "ok", "okay", "yes", "yes please", "xem thu", "cho xem", "dong y xem");
    private static final Set<String> NEGATIVE = Set.of("khong", "khong can", "thoi", "no", "no thanks");

    private static final Map<String, List<String>> CATEGORY_ALIASES = Map.ofEntries(
            Map.entry("demo-headphones", List.of("tai nghe", "headphone", "headphones", "headset", "headsets", "earbud", "earbuds")),
            Map.entry("laptops", List.of("laptop", "may tinh xach tay", "notebook")),
            Map.entry("computer-accessories", List.of("phu kien may tinh", "ban phim", "keyboard", "chuot", "mouse")),
            Map.entry("mobile-gadgets", List.of("dien thoai", "smartphone", "phone", "phu kien dien thoai")),
            Map.entry("cameras", List.of("may anh", "camera")),
            Map.entry("watches", List.of("dong ho", "watch")),
            Map.entry("perfume", List.of("nuoc hoa", "fragrance")),
            Map.entry("beauty", List.of("my pham", "lam dep")),
            Map.entry("home-appliances", List.of("do gia dung", "dien gia dung")),
            Map.entry("home-living", List.of("noi that", "nha cua")),
            Map.entry("books-stationery", List.of("sach", "van phong pham", "stationery")),
            Map.entry("toys", List.of("do choi", "toy")),
            Map.entry("dresses", List.of("vay", "dam", "dress")),
            Map.entry("women-clothes", List.of("quan ao nu", "thoi trang nu")),
            Map.entry("men-clothes", List.of("quan ao nam", "thoi trang nam")),
            Map.entry("women-shoes", List.of("giay nu", "giay cao got")),
            Map.entry("men-shoes", List.of("giay nam")),
            Map.entry("sport-outdoor", List.of("the thao", "ngoai troi")));

    private final ProductAdviceRepository catalog;
    private final GeminiProductAdviceClient gemini;
    private final CommissionService commissions;
    private final CurrentUserProvider currentUser;

    public ProductAdviceService(ProductAdviceRepository catalog, GeminiProductAdviceClient gemini,
            CommissionService commissions, CurrentUserProvider currentUser) {
        this.catalog = catalog;
        this.gemini = gemini;
        this.commissions = commissions;
        this.currentUser = currentUser;
    }

    public ProductAdviceResponse advise(ProductAdviceRequest request) {
        Criteria previous = request.criteria() == null ? Criteria.EMPTY : request.criteria();
        String message = normalize(request.message());
        boolean asksAboutCommission = message.matches(".*\\b(hoa hong|commission|phi san|platform fee)\\b.*");
        if (request.faqAudience() != null || request.commissionFaq() || asksAboutCommission) {
            FaqAudience audience = request.faqAudience();
            if (audience == null) {
                audience = currentUser.hasAuthority(Constants.ROLE_ADMIN) ? FaqAudience.ADMIN : FaqAudience.SELLER;
            }
            return answerFaq(previous.withBudgetConsentPending(false), message, audience, asksAboutCommission);
        }
        if (previous.awaitingBudgetConsent() && previous.maxPrice() != null) {
            Consent consent = readConsent(message.replaceAll("[.,-]+", " ").replaceAll(" +", " ").strip());
            if (consent == Consent.YES) {
                return search(previous, true);
            }
            if (consent == Consent.NO) {
                return reply(Outcome.NO_MATCH, previous.withBudgetConsentPending(false));
            }
        }

        Intent signals = readMessage(message);
        Intent model = gemini.extract(PRIVATE_TEXT.matcher(request.message()).replaceAll("[redacted]"))
                .orElse(Intent.EMPTY);
        return merge(previous, message, signals, model)
                .map(criteria -> criteria.categoryId() == null && !StringUtils.hasText(criteria.keyword())
                        ? reply(Outcome.ASK_NEEDS, criteria) : search(criteria, false))
                .orElseGet(() -> reply(Outcome.ASK_NEEDS, previous.withBudgetConsentPending(false)));
    }

    private ProductAdviceResponse answerFaq(Criteria criteria, String message, FaqAudience audience,
            boolean asksAboutCommission) {
        String requiredRole = switch (audience) {
            case BUYER -> Constants.ROLE_BUYER;
            case SELLER -> Constants.ROLE_SELLER;
            case ADMIN -> Constants.ROLE_ADMIN;
        };
        if (!currentUser.hasAuthority(requiredRole)) {
            throw new AccessDeniedException("This chat is restricted to its assigned role");
        }

        if (audience == FaqAudience.BUYER) {
            return reply(buyerGuide(message), criteria);
        }
        if (!asksAboutCommission) {
            Outcome guide = audience == FaqAudience.ADMIN ? administrationGuide(message) : managementGuide(message);
            if (guide != null) {
                return reply(guide, criteria);
            }
        }
        return commissionPolicy(criteria, message, asksAboutCommission,
                currentUser.hasAuthority("COMMISSION_CONFIG_READ"));
    }

    private Outcome buyerGuide(String message) {
        if (message.matches(".*\\b(mo shop|mo cua hang|tao shop|dang ky ban hang|tro thanh nguoi ban|open (a |my )?shop|become a seller)\\b.*")) {
            return Outcome.FAQ_OPEN_SHOP;
        }
        if (message.matches(".*\\b(trang thai don|theo doi don|tra cuu don|don mua|track (an? |my )?orders?|order status)\\b.*")) {
            return Outcome.FAQ_TRACK_ORDER;
        }
        if (message.matches(".*\\b(thanh toan|chuyen khoan|payment|zalopay|cod)\\b.*")) {
            return Outcome.FAQ_PAYMENT_METHODS;
        }
        return Outcome.FAQ_UNSUPPORTED;
    }

    private Outcome administrationGuide(String message) {
        if (!message.matches(".*\\b(zalopay|zalo pay)\\b.*")) {
            return null;
        }
        if (message.matches(".*\\b(callback|webhook|xac minh|verify)\\b.*")) {
            return Outcome.FAQ_ZALOPAY_CALLBACK;
        }
        if (message.matches(".*\\b(cau hinh|thiet lap|config|configure|setup|settings|api key)\\b.*")) {
            return Outcome.FAQ_ZALOPAY_CONFIGURATION;
        }
        return Outcome.FAQ_ZALOPAY_INTEGRATION;
    }

    private Outcome managementGuide(String message) {
        if (message.matches(".*\\b(dang san pham|them san pham|tao san pham|list (a |my )?products?|add (a |my )?products?)\\b.*")) {
            return Outcome.FAQ_LIST_PRODUCT;
        }
        if (message.matches(".*\\b(xu ly don|xac nhan don|giao hang|quan ly don hang|process (an? |my )?orders?|confirm (an? |my )?orders?|ship (an? |my )?orders?|manage orders)\\b.*")) {
            return Outcome.FAQ_PROCESS_ORDER;
        }
        if (message.matches(".*\\b(doanh so|doanh thu|bao cao ban hang|thong ke ban hang|sales|revenue)\\b.*")) {
            return Outcome.FAQ_SALES_OVERVIEW;
        }
        return null;
    }

    private ProductAdviceResponse commissionPolicy(Criteria criteria, String message,
            boolean asksAboutCommission, boolean canReadCommission) {
        CatalogCategory category = findCategory(catalog.findActiveCategories(), message);
        if (!asksAboutCommission && category == null
                && !message.matches(".*\\b(mac dinh|ty le|cach tinh|default|rate|calculation|calculate)\\b.*")) {
            return reply(Outcome.FAQ_UNSUPPORTED, criteria.withBudgetConsentPending(false));
        }
        CommissionConfigResponse config = null;
        if (category != null && canReadCommission) {
            LocalDate today = LocalDate.now();
            config = commissions.getConfigs().stream()
                    .filter(item -> item.getCategoryId() != null && item.getCategoryId() == category.id())
                    .filter(item -> !item.getEffectiveFrom().isAfter(today))
                    .max(Comparator.comparing(CommissionConfigResponse::getEffectiveFrom))
                    .orElse(null);
        }
        CommissionPolicy policy = new CommissionPolicy(Constants.DEFAULT_CATEGORY_COMMISSION_RATE,
                category == null ? null : category.name(), config == null ? null : config.getRate(),
                config == null ? null : config.getEffectiveFrom());
        return new ProductAdviceResponse(Outcome.COMMISSION_POLICY, criteria.withBudgetConsentPending(false),
                List.of(), false, policy, null);
    }

    private ProductAdviceResponse search(Criteria supplied, boolean aboveBudget) {
        Criteria criteria = supplied.withBudgetConsentPending(false);
        BigDecimal budget = criteria.maxPrice() == null ? null : BigDecimal.valueOf(criteria.maxPrice());
        BigDecimal upperBound = budget != null && criteria.exclusivePrice() ? budget.subtract(PRICE_STEP) : budget;
        CatalogMatches matches = findMatches(criteria, aboveBudget ? null : upperBound, aboveBudget ? upperBound : null);
        if (!matches.products().isEmpty()) {
            return new ProductAdviceResponse(aboveBudget ? Outcome.ABOVE_BUDGET : Outcome.MATCHES,
                    criteria, withEvidence(criteria, matches.products()), matches.incomplete(), null, null);
        }
        if (matches.incomplete()) {
            return new ProductAdviceResponse(Outcome.MISSING_SPECIFICATIONS, criteria, List.of(), true, null, null);
        }
        if (!aboveBudget && budget != null) {
            CatalogMatches alternatives = findMatches(criteria, null, upperBound);
            if (!alternatives.products().isEmpty()) {
                return new ProductAdviceResponse(Outcome.ASK_BUDGET_CONSENT, criteria.withBudgetConsentPending(true),
                        List.of(), false, null, alternatives.products().getFirst().price());
            }
        }
        return reply(Outcome.NO_MATCH, criteria);
    }

    private CatalogMatches findMatches(Criteria criteria, BigDecimal maxPrice, BigDecimal abovePrice) {
        List<Candidate> candidates = catalog.findCandidates(criteria.categoryId(), criteria.keyword(), maxPrice, abovePrice);
        if (candidates.isEmpty()) {
            return new CatalogMatches(List.of(), false);
        }
        Map<Long, List<Attribute>> attributes = catalog.findAttributes(candidates.stream().map(Candidate::productId).toList())
                .stream()
                .collect(Collectors.groupingBy(ProductAttribute::productId,
                        Collectors.mapping(ProductAttribute::attribute, Collectors.toList())));

        List<Suggestion> products = new ArrayList<>();
        boolean incomplete = false;
        for (Candidate candidate : candidates) {
            List<Attribute> specs = attributes.getOrDefault(candidate.productId(), List.of());
            Match match = evaluate(specs, criteria);
            if (match == Match.UNKNOWN) {
                incomplete = true;
            }
            if (match == Match.MATCH && products.size() < SUGGESTION_LIMIT) {
                products.add(new Suggestion(candidate.productId(), candidate.name(), candidate.variantId(),
                        candidate.variantName(), candidate.price(), candidate.imageUrl(), specs));
            }
        }
        return new CatalogMatches(products, incomplete);
    }

    private record CatalogMatches(List<Suggestion> products, boolean incomplete) {
    }

    private List<Suggestion> withEvidence(Criteria criteria, List<Suggestion> products) {
        List<Evidence> evidence = gemini.findEvidence(criteria, products);
        return products.stream().map(product -> {
            List<String> names = evidence.stream()
                    .filter(entry -> entry != null && entry.productId() == product.productId())
                    .findFirst()
                    .map(Evidence::attributeNames)
                    .orElseGet(List::of);
            List<Attribute> relevant = product.specifications().stream()
                    .filter(attribute -> isRequestedAttribute(attribute, criteria))
                    .toList();
            List<Attribute> attributes = Stream.concat(
                    relevant.stream().filter(attribute -> names.contains(attribute.name())), relevant.stream())
                    .distinct()
                    .toList();
            return new Suggestion(product.productId(), product.name(), product.variantId(), product.variantName(),
                    product.price(), product.imageUrl(), attributes.isEmpty() ? product.specifications() : attributes);
        }).toList();
    }

    private boolean isRequestedAttribute(Attribute attribute, Criteria criteria) {
        String name = normalize(attribute.name());
        return (criteria.microphoneRequired() && MICROPHONE_ATTRIBUTE.matcher(name).matches())
                || (criteria.connection() != null && CONNECTION_ATTRIBUTE.matcher(name).matches());
    }

    private Match evaluate(List<Attribute> attributes, Criteria criteria) {
        Match mic = criteria.microphoneRequired()
                ? attributeMatch(attributes, MICROPHONE_ATTRIBUTE, value -> {
                    if (value.matches("^(khong|no|none|false|0)$|^(khong co|without)\\b.*")) {
                        return Match.MISMATCH;
                    }
                    return value.matches("^(co|yes|true|1|tich hop|built-in)(\\b.*)?$")
                            ? Match.MATCH : Match.UNKNOWN;
                })
                : Match.MATCH;
        Match connection = Match.MATCH;
        if (criteria.connection() != null) {
            connection = attributeMatch(attributes, CONNECTION_ATTRIBUTE, value -> {
                Connection found = readConnection(value);
                if (found == null) {
                    return Match.UNKNOWN;
                }
                return found == criteria.connection() ? Match.MATCH : Match.MISMATCH;
            });
        }
        if (mic == Match.MISMATCH || connection == Match.MISMATCH) {
            return Match.MISMATCH;
        }
        return mic == Match.UNKNOWN || connection == Match.UNKNOWN ? Match.UNKNOWN : Match.MATCH;
    }

    private Match attributeMatch(List<Attribute> attributes, Pattern names,
            Function<String, Match> assess) {
        Match result = Match.UNKNOWN;
        for (Attribute attribute : attributes) {
            if (!names.matcher(normalize(attribute.name())).matches()) {
                continue;
            }
            Match match = assess.apply(normalize(attribute.value()));
            if (match == Match.MATCH) {
                return Match.MATCH;
            }
            if (match == Match.MISMATCH) {
                result = Match.MISMATCH;
            }
        }
        return result;
    }

    private Optional<Criteria> merge(Criteria previous, String message, Intent signals, Intent model) {
        List<CatalogCategory> categories = catalog.findActiveCategories();
        CatalogCategory category = findCategory(categories, message);
        if (category == null && !message.contains(" ") && signals.keyword() == null
                && signals.maxPrice() == null && signals.connection() == null && signals.microphoneRequired() == null) {
            return Optional.empty();
        }
        if (category == null && StringUtils.hasText(model.category())) {
            category = findCategory(categories, normalize(model.category()));
        }
        Long categoryId = category == null ? previous.categoryId() : Long.valueOf(category.id());
        boolean categoryChanged = category != null && !categoryId.equals(previous.categoryId());

        Long price = signals.maxPrice();
        if (price == null && BUDGET_CONTEXT.matcher(message).find()) {
            price = model.maxPrice();
        }
        boolean hasNewBudget = price != null && price >= 1 && price <= MAX_BUDGET;

        String keyword = signals.keyword();
        if (StringUtils.hasText(model.keyword()) && model.keyword().length() <= 80) {
            String proposed = normalize(model.keyword());
            if (StringUtils.hasText(proposed) && message.contains(proposed)
                    && (category == null || categoryTerms(category).noneMatch(proposed::equals))) {
                keyword = model.keyword().strip();
            }
        }
        if (keyword == null && category != null) {
            keyword = categoryProductTerm(category, message);
        }
        Connection connection = signals.connection() != null ? signals.connection() : model.connection();
        Boolean mic = signals.microphoneRequired() != null ? signals.microphoneRequired() : model.microphoneRequired();
        if (category == null && keyword == null && !hasNewBudget && connection == null && mic == null) {
            return Optional.empty();
        }

        if (keyword == null && !categoryChanged) {
            keyword = previous.keyword();
        }
        if (connection == null && !categoryChanged) {
            connection = previous.connection();
        }
        boolean exclusivePrice = hasNewBudget && EXCLUSIVE_BUDGET.matcher(message).find();
        if (!hasNewBudget) {
            price = categoryChanged ? null : previous.maxPrice();
            exclusivePrice = !categoryChanged && previous.exclusivePrice();
        }
        boolean microphoneRequired = mic == null ? !categoryChanged && previous.microphoneRequired() : mic;
        return Optional.of(new Criteria(categoryId, price, exclusivePrice, keyword, connection, microphoneRequired, false));
    }

    private CatalogCategory findCategory(List<CatalogCategory> categories, String query) {
        String text = " " + query.replaceAll("[.,-]+", " ").replaceAll(" +", " ") + " ";
        return categories.stream()
                .map(category -> new CategoryMatch(category, matchLength(category, text)))
                .filter(match -> match.length() > 0)
                .max(Comparator.comparingInt(CategoryMatch::length))
                .map(CategoryMatch::category)
                .orElse(null);
    }

    private int matchLength(CatalogCategory category, String text) {
        return categoryTerms(category).filter(term -> !term.isBlank() && text.contains(" " + term + " "))
                .mapToInt(String::length)
                .max()
                .orElse(0);
    }

    private Stream<String> categoryTerms(CatalogCategory category) {
        return Stream.concat(Stream.of(normalize(category.name()), normalize(category.slug().replace('-', ' '))),
                CATEGORY_ALIASES.getOrDefault(category.slug(), List.of()).stream());
    }

    private String categoryProductTerm(CatalogCategory category, String message) {
        if ("computer-accessories".equals(category.slug())) {
            if (message.matches(".*\\b(ban phim|keyboard)\\b.*")) {
                return message.contains("keyboard") ? "keyboard" : "bàn phím";
            }
            if (message.matches(".*\\b(chuot|mouse)\\b.*")) {
                return message.contains("mouse") ? "mouse" : "chuột";
            }
        }
        return null;
    }

    private record CategoryMatch(CatalogCategory category, int length) {
    }

    private Intent readMessage(String message) {
        var model = MODEL.matcher(message);
        var brand = BRAND.matcher(message);
        String keyword = null;
        if (model.find()) {
            keyword = model.group();
        } else if (brand.find()) {
            keyword = brand.group();
        }
        Boolean mic = null;
        if (message.matches(".*\\b(khong can|khong yeu cau|no need for|do not need) (a )?(mic|micro|microphone)\\b.*")) {
            mic = false;
        } else if (message.matches(".*\\b(co|can|kem|with|need) (a )?(mic|micro|microphone)\\b.*")) {
            mic = true;
        }
        return new Intent(null, readBudget(message), keyword,
                readConnection(message), mic);
    }

    private Long readBudget(String message) {
        var matcher = BUDGET.matcher(message);
        while (matcher.find()) {
            String digits = matcher.group(1);
            String unit = matcher.group(2);
            boolean scaled = unit != null && Set.of("trieu", "tr", "nghin", "ngan", "million", "thousand", "k", "m").contains(unit);
            boolean grouped = digits.matches("[0-9]{1,3}(?:[.,][0-9]{3})+");
            if (unit == null && !grouped && !digits.matches("[0-9]{5,10}")) {
                continue;
            }
            String number = grouped ? digits.replace(".", "").replace(",", "") : digits.replace(',', '.');
            try {
                BigDecimal amount = new BigDecimal(number);
                if (scaled) {
                    int scale = Set.of("trieu", "tr", "million", "m").contains(unit) ? 6 : 3;
                    amount = amount.movePointRight(scale);
                }
                return amount.setScale(0, RoundingMode.DOWN).longValueExact();
            } catch (ArithmeticException | NumberFormatException exception) {
                return null;
            }
        }
        return null;
    }

    private Connection readConnection(String value) {
        if (value.matches(".*\\b(khong day|wireless|bluetooth)\\b.*")) {
            return Connection.WIRELESS;
        }
        if (value.matches(".*\\b(co day|wired|3[.,]5\\s*mm|usb)\\b.*")) {
            return Connection.WIRED;
        }
        return null;
    }

    private Consent readConsent(String message) {
        if (AFFIRMATIVE.contains(message)) {
            return Consent.YES;
        }
        return NEGATIVE.contains(message) ? Consent.NO : null;
    }

    private ProductAdviceResponse reply(Outcome outcome, Criteria criteria) {
        return new ProductAdviceResponse(outcome, criteria, List.of(), false, null, null);
    }

    private String normalize(String value) {
        return Normalizer.normalize(value == null ? "" : value, Normalizer.Form.NFD)
                .replaceAll("\\p{M}+", "").toLowerCase(Locale.ROOT).replace('đ', 'd')
                .replaceAll("[^a-z0-9.,-]+", " ").replaceAll("[.!?,]+$", "").strip();
    }

    private enum Consent {
        YES, NO
    }

    private enum Match {
        MATCH, MISMATCH, UNKNOWN
    }
}
