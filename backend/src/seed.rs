use crate::models::{Address, AppNotification, Product, ProductVariant};

pub fn categories() -> Vec<String> {
    vec!["Sarees", "Kurtis", "Suits", "Lehengas", "Men's Wear"]
        .into_iter()
        .map(String::from)
        .collect()
}

fn v(name: &str, color_hex: &str, image: &str) -> ProductVariant {
    ProductVariant {
        name: name.to_string(),
        color_hex: color_hex.to_string(),
        image: image.to_string(),
    }
}

fn p(
    id: &str,
    name: &str,
    category: &str,
    image: &str,
    price: u32,
    mrp: u32,
    variants: Vec<ProductVariant>,
) -> Product {
    let discount_pct = (((mrp - price) as f64) * 100.0 / (mrp as f64)).round() as u32;
    Product {
        id: id.to_string(),
        name: name.to_string(),
        category: category.to_string(),
        image: image.to_string(),
        price,
        mrp,
        discount_pct,
        variants,
    }
}

pub fn products() -> Vec<Product> {
    let saree_v = vec![
        v("Maroon", "#6B0A1E", "assets/images/p1.png"),
        v("Crimson", "#B30D36", "assets/images/cat_saree.jpg"),
        v("Emerald", "#0E6245", "assets/images/p3.png"),
    ];
    let kurti_v = vec![
        v("Teal", "#0F6D78", "assets/images/p4_teal_kurti.jpg"),
        v("Wine", "#6B0A1E", "assets/images/cat_kurti.jpg"),
        v("Plum", "#5D1D4E", "assets/images/p2.png"),
    ];
    let suit_v = vec![
        v("Champagne", "#E7B8A8", "assets/images/p5_organza_suit.jpg"),
        v("Burgundy", "#6F0C24", "assets/images/cat_suit.jpg"),
        v("Royal Purple", "#5C1E5A", "assets/images/p2.png"),
    ];
    let lehenga_v = vec![
        v("Dusty Rose", "#B85C6F", "assets/images/cat_lehenga.jpg"),
        v("Emerald", "#0E6245", "assets/images/p7_emerald_lehenga.jpg"),
        v("Crimson", "#8C0E2A", "assets/images/p1.png"),
    ];
    let men_v = vec![
        v("Royal Maroon", "#6B0A1E", "assets/images/cat_men.jpg"),
        v("Navy Blue", "#1A2B52", "assets/images/p6_navy_sherwani.jpg"),
    ];

    vec![
        // Sarees (6)
        p("1", "Maroon Zari Silk Saree", "Sarees", "assets/images/p1.png", 1499, 2499, saree_v.clone()),
        p("2", "Crimson Gold Bridal Saree", "Sarees", "assets/images/cat_saree.jpg", 2199, 3699, saree_v.clone()),
        p("3", "Emerald Banarasi Saree", "Sarees", "assets/images/p3.png", 1299, 1999, saree_v.clone()),
        p("4", "Royal Kanjivaram Silk Saree", "Sarees", "assets/images/cat_saree.jpg", 2799, 4499, saree_v.clone()),
        p("5", "Festive Velvet Border Saree", "Sarees", "assets/images/p1.png", 1699, 2799, saree_v.clone()),
        p("6", "Handloom Zari Tissue Saree", "Sarees", "assets/images/p3.png", 1899, 3199, saree_v),
        // Kurtis (6)
        p("7", "Teal Georgette Anarkali Kurti", "Kurtis", "assets/images/p4_teal_kurti.jpg", 1199, 1999, kurti_v.clone()),
        p("8", "Wine Embroidered Kurti", "Kurtis", "assets/images/cat_kurti.jpg", 899, 1599, kurti_v.clone()),
        p("9", "Festive Zari Work Kurti", "Kurtis", "assets/images/p2.png", 949, 1699, kurti_v.clone()),
        p("10", "Flared Mirror Work Kurti", "Kurtis", "assets/images/p4_teal_kurti.jpg", 1299, 2199, kurti_v.clone()),
        p("11", "Daily Cotton Chikankari Kurti", "Kurtis", "assets/images/cat_kurti.jpg", 699, 1299, kurti_v.clone()),
        p("12", "Partywear Sequined Kurti", "Kurtis", "assets/images/p2.png", 1099, 1899, kurti_v),
        // Suits (6)
        p("13", "Champagne Organza Suit Set", "Suits", "assets/images/p5_organza_suit.jpg", 1899, 3199, suit_v.clone()),
        p("14", "Royal Burgundy Salwar Suit", "Suits", "assets/images/cat_suit.jpg", 1699, 2799, suit_v.clone()),
        p("15", "Royal Purple Suit Set", "Suits", "assets/images/p2.png", 1799, 2999, suit_v.clone()),
        p("16", "Floral Dupatta Patiala Suit", "Suits", "assets/images/p5_organza_suit.jpg", 1499, 2599, suit_v.clone()),
        p("17", "Velvet Zari Palazzo Suit", "Suits", "assets/images/cat_suit.jpg", 2299, 3799, suit_v.clone()),
        p("18", "Festive Straight Cut Suit", "Suits", "assets/images/p2.png", 1599, 2699, suit_v),
        // Lehengas (6)
        p("19", "Dusty Rose Bridal Lehenga", "Lehengas", "assets/images/cat_lehenga.jpg", 3999, 6999, lehenga_v.clone()),
        p("20", "Bridal Crimson Silk Lehenga", "Lehengas", "assets/images/p1.png", 3499, 5999, lehenga_v.clone()),
        p("21", "Emerald Velvet Bridal Lehenga", "Lehengas", "assets/images/p7_emerald_lehenga.jpg", 4299, 7499, lehenga_v.clone()),
        p("22", "Heavy Zardozi Wedding Lehenga", "Lehengas", "assets/images/cat_lehenga.jpg", 5499, 8999, lehenga_v.clone()),
        p("23", "Reception Sequin Lehenga", "Lehengas", "assets/images/p7_emerald_lehenga.jpg", 3799, 6499, lehenga_v.clone()),
        p("24", "Sangeet Designer Lehenga", "Lehengas", "assets/images/p1.png", 2999, 5199, lehenga_v),
        // Men's Wear (6)
        p("25", "Royal Maroon Silk Kurta", "Men's Wear", "assets/images/cat_men.jpg", 1499, 2499, men_v.clone()),
        p("26", "Classic Navy Kurta Pajama", "Men's Wear", "assets/images/p6_navy_sherwani.jpg", 1399, 2299, men_v.clone()),
        p("27", "Wedding Embroidered Sherwani", "Men's Wear", "assets/images/p6_navy_sherwani.jpg", 2999, 4999, men_v.clone()),
        p("28", "Festive Brocade Nehru Jacket", "Men's Wear", "assets/images/cat_men.jpg", 1799, 2999, men_v.clone()),
        p("29", "Pathani Silk Kurta Set", "Men's Wear", "assets/images/cat_men.jpg", 1299, 2199, men_v.clone()),
        p("30", "Groom Velvet Sherwani Set", "Men's Wear", "assets/images/p6_navy_sherwani.jpg", 4499, 7499, men_v),
    ]
}

pub fn addresses() -> Vec<Address> {
    vec![Address {
        id: "addr-1".to_string(),
        name: "Priya Sharma".to_string(),
        phone: "+91 98765 43210".to_string(),
        line: "12, Rose Garden Lane, Civil Lines".to_string(),
        city: "Jaipur".to_string(),
        pincode: "302006".to_string(),
        is_default: true,
    }]
}

pub fn notifications() -> Vec<AppNotification> {
    vec![
        AppNotification {
            id: "n1".to_string(),
            title: "Flat 50% OFF Live".to_string(),
            body: "Use code JMV10 at checkout for an extra 10% off your order.".to_string(),
            time: "2h ago".to_string(),
            is_read: false,
        },
        AppNotification {
            id: "n2".to_string(),
            title: "New Festive Arrivals".to_string(),
            body: "Explore the latest Royal Silk & Zari saree collection.".to_string(),
            time: "1d ago".to_string(),
            is_read: false,
        },
    ]
}
