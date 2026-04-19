# WooCommerce Hook Reference

## Product Hooks

### Actions
| Hook | Parameters | When |
|------|-----------|------|
| `woocommerce_before_single_product` | — | Before single product template |
| `woocommerce_after_single_product` | — | After single product template |
| `woocommerce_before_single_product_summary` | — | Before product title/price/desc |
| `woocommerce_after_single_product_summary` | — | After product summary (tabs, related) |
| `woocommerce_single_product_summary` | — | Product title, price, excerpt, add to cart |
| `woocommerce_product_thumbnails` | — | Product gallery thumbnails |
| `woocommerce_before_shop_loop_item` | — | Before product in loop |
| `woocommerce_after_shop_loop_item` | — | After product in loop |
| `woocommerce_before_add_to_cart_button` | — | Before add to cart button |
| `woocommerce_after_add_to_cart_button` | — | After add to cart button |
| `woocommerce_process_product_meta` | `$post_id` | When product is saved |
| `woocommerce_product_options_general_product_data` | — | General tab in product edit |
| `woocommerce_product_options_inventory_product_data` | — | Inventory tab |
| `woocommerce_product_options_shipping_product_data` | — | Shipping tab |
| `woocommerce_product_options_advanced` | — | Advanced tab |

### Filters
| Hook | Parameters | What it filters |
|------|-----------|----------------|
| `woocommerce_product_get_price` | `$price, $product` | Product price |
| `woocommerce_product_get_regular_price` | `$price, $product` | Regular price |
| `woocommerce_product_get_sale_price` | `$price, $product` | Sale price |
| `woocommerce_get_price_html` | `$html, $product` | Price display HTML |
| `woocommerce_product_tabs` | `$tabs` | Product page tabs |
| `woocommerce_product_data_tabs` | `$tabs` | Admin product data tabs |
| `woocommerce_is_purchasable` | `$purchasable, $product` | Whether product can be purchased |
| `woocommerce_product_is_in_stock` | `$in_stock, $product` | Stock status |

## Cart Hooks

### Actions
| Hook | Parameters | When |
|------|-----------|------|
| `woocommerce_add_to_cart` | `$cart_item_key, $product_id, $quantity, $variation_id, $variation, $cart_item_data` | Item added to cart |
| `woocommerce_cart_item_removed` | `$cart_item_key, $cart` | Item removed from cart |
| `woocommerce_before_cart` | — | Before cart template |
| `woocommerce_after_cart` | — | After cart template |
| `woocommerce_before_cart_table` | — | Before cart items table |
| `woocommerce_after_cart_table` | — | After cart items table |
| `woocommerce_cart_contents` | — | Cart table rows |
| `woocommerce_cart_collaterals` | — | Cart totals area |
| `woocommerce_before_calculate_totals` | `$cart` | Before totals calculation |
| `woocommerce_cart_updated` | — | After cart is updated |
| `woocommerce_applied_coupon` | `$coupon_code` | After coupon applied |
| `woocommerce_removed_coupon` | `$coupon_code` | After coupon removed |

### Filters
| Hook | Parameters | What it filters |
|------|-----------|----------------|
| `woocommerce_add_cart_item_data` | `$cart_item_data, $product_id, $variation_id` | Custom cart item data |
| `woocommerce_add_to_cart_validation` | `$passed, $product_id, $quantity` | Add to cart validation |
| `woocommerce_cart_item_name` | `$name, $cart_item, $cart_item_key` | Cart item display name |
| `woocommerce_cart_item_price` | `$price, $cart_item, $cart_item_key` | Cart item price display |
| `woocommerce_cart_item_quantity` | `$input, $cart_item_key, $cart_item` | Cart item quantity input |
| `woocommerce_cart_item_subtotal` | `$subtotal, $cart_item, $cart_item_key` | Cart item subtotal |
| `woocommerce_cart_shipping_method_full_label` | `$label, $method` | Shipping method label |

## Checkout Hooks

### Actions
| Hook | Parameters | When |
|------|-----------|------|
| `woocommerce_before_checkout_form` | `$checkout` | Before checkout form |
| `woocommerce_after_checkout_form` | `$checkout` | After checkout form |
| `woocommerce_checkout_before_customer_details` | — | Before billing/shipping fields |
| `woocommerce_checkout_after_customer_details` | — | After billing/shipping fields |
| `woocommerce_before_checkout_billing_form` | `$checkout` | Before billing fields |
| `woocommerce_after_checkout_billing_form` | `$checkout` | After billing fields |
| `woocommerce_before_checkout_shipping_form` | `$checkout` | Before shipping fields |
| `woocommerce_after_checkout_shipping_form` | `$checkout` | After shipping fields |
| `woocommerce_before_order_notes` | `$checkout` | Before order notes |
| `woocommerce_after_order_notes` | `$checkout` | After order notes |
| `woocommerce_checkout_process` | — | Checkout validation |
| `woocommerce_checkout_create_order` | `$order, $data` | Order being created |
| `woocommerce_checkout_order_created` | `$order` | After order created |
| `woocommerce_checkout_order_processed` | `$order_id, $posted_data, $order` | After order processed |
| `woocommerce_review_order_before_payment` | — | Before payment section |
| `woocommerce_review_order_after_payment` | — | After payment section |
| `woocommerce_thankyou` | `$order_id` | Thank you page |
| `woocommerce_thankyou_{gateway_id}` | `$order_id` | Gateway-specific thank you |

### Filters
| Hook | Parameters | What it filters |
|------|-----------|----------------|
| `woocommerce_checkout_fields` | `$fields` | All checkout fields |
| `woocommerce_billing_fields` | `$fields, $country` | Billing fields |
| `woocommerce_shipping_fields` | `$fields, $country` | Shipping fields |
| `woocommerce_checkout_posted_data` | `$data` | Posted checkout data |
| `woocommerce_order_button_text` | `$text` | Place order button text |

## Order Hooks

### Actions
| Hook | Parameters | When |
|------|-----------|------|
| `woocommerce_new_order` | `$order_id, $order` | New order created |
| `woocommerce_payment_complete` | `$order_id` | Payment completed |
| `woocommerce_order_status_changed` | `$order_id, $old_status, $new_status, $order` | Status changes |
| `woocommerce_order_status_{status}` | `$order_id, $order` | Specific status reached |
| `woocommerce_order_status_{from}_to_{to}` | `$order_id, $order` | Specific transition |
| `woocommerce_order_refunded` | `$order_id, $refund_id` | Order refunded |
| `woocommerce_before_order_item_meta` | `$item_id, $item, $order` | Before order item meta display |
| `woocommerce_after_order_item_meta` | `$item_id, $item, $order` | After order item meta display |

### Filters
| Hook | Parameters | What it filters |
|------|-----------|----------------|
| `woocommerce_order_number` | `$order_number, $order` | Display order number |
| `woocommerce_order_formatted_line_subtotal` | `$subtotal, $item, $order` | Line item subtotal |
| `woocommerce_get_order_item_totals` | `$total_rows, $order, $tax_display` | Order totals rows |
| `woocommerce_order_actions` | `$actions` | Admin order actions dropdown |
| `woocommerce_valid_order_statuses_for_payment` | `$statuses, $order` | Statuses that allow payment |

## Admin Hooks

### Actions
| Hook | Parameters | When |
|------|-----------|------|
| `woocommerce_admin_order_data_after_billing_address` | `$order` | After billing in admin order |
| `woocommerce_admin_order_data_after_shipping_address` | `$order` | After shipping in admin order |
| `woocommerce_admin_order_data_after_order_details` | `$order` | After order details in admin |
| `woocommerce_process_shop_order_meta` | `$order_id, $post` | Admin order save |
| `woocommerce_settings_tabs` | — | Settings tabs |
| `woocommerce_settings_tabs_{tab}` | — | Specific settings tab content |
| `woocommerce_update_options_{tab}` | — | Settings tab save |

### Filters
| Hook | Parameters | What it filters |
|------|-----------|----------------|
| `woocommerce_settings_tabs_array` | `$tabs` | Settings page tabs |
| `woocommerce_admin_billing_fields` | `$fields` | Admin billing fields |
| `woocommerce_admin_shipping_fields` | `$fields` | Admin shipping fields |

## Email Hooks

### Actions
| Hook | Parameters | When |
|------|-----------|------|
| `woocommerce_email_before_order_table` | `$order, $sent_to_admin, $plain_text, $email` | Before order table in email |
| `woocommerce_email_after_order_table` | `$order, $sent_to_admin, $plain_text, $email` | After order table in email |
| `woocommerce_email_order_details` | `$order, $sent_to_admin, $plain_text, $email` | Order details section |
| `woocommerce_email_customer_details` | `$order, $sent_to_admin, $plain_text, $email` | Customer details section |
| `woocommerce_email_header` | `$email_heading, $email` | Email header |
| `woocommerce_email_footer` | `$email` | Email footer |

### Filters
| Hook | Parameters | What it filters |
|------|-----------|----------------|
| `woocommerce_email_classes` | `$emails` | Registered email classes |
| `woocommerce_email_subject_{email_id}` | `$subject, $order, $email` | Email subject |
| `woocommerce_email_heading_{email_id}` | `$heading, $order, $email` | Email heading |
| `woocommerce_email_recipient_{email_id}` | `$recipient, $order, $email` | Email recipient |
| `woocommerce_email_styles` | `$css` | Email CSS |

## Payment Gateway Hooks

| Hook | Parameters | When |
|------|-----------|------|
| `woocommerce_payment_gateways` | `$gateways` | Register payment gateways |
| `woocommerce_available_payment_gateways` | `$gateways` | Filter available gateways |
| `woocommerce_payment_complete` | `$order_id` | Payment completed |
| `woocommerce_payment_complete_order_status` | `$status, $order_id, $order` | Status after payment |

## Shipping Hooks

| Hook | Parameters | When |
|------|-----------|------|
| `woocommerce_shipping_methods` | `$methods` | Register shipping methods |
| `woocommerce_package_rates` | `$rates, $package` | Filter shipping rates |
| `woocommerce_shipping_zone_shipping_methods` | `$methods, $raw_methods, $allowed_classes, $zone` | Zone methods |
| `woocommerce_calculated_shipping` | — | After shipping calculated |

## Account Hooks

| Hook | Parameters | When |
|------|-----------|------|
| `woocommerce_account_dashboard` | — | My Account dashboard |
| `woocommerce_account_{endpoint}_endpoint` | — | Custom account endpoint |
| `woocommerce_account_menu_items` | `$items` | My Account menu items |
| `woocommerce_before_account_orders` | `$has_orders` | Before orders list |
| `woocommerce_save_account_details` | `$user_id` | Account details saved |
| `woocommerce_save_account_details_errors` | `$errors, $user` | Account validation |
