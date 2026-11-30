import { useCallback, useEffect, useRef, useState } from 'react';
import {
  Boxes,
  Bell,
  Edit3,
  LayoutDashboard,
  MessageSquare,
  ImagePlus,
  Package,
  Plus,
  RefreshCw,
  Send,
  ShoppingBag,
  Star,
  Trash2,
  TrendingUp,
} from 'lucide-react';
import DashboardShell from '../components/DashboardShell';
import {
  deleteSellerProduct,
  fetchSellerOverview,
  fetchSellerProducts,
  fetchSellerSales,
  saveSellerProduct,
  updateSellerOrderStatus,
  updateSellerStock,
} from '../portalApi';
import {
  hasActiveShopMembership,
  sendSellerMessage,
  watchSellerConversationMessages,
  watchSellerConversations,
  markSellerConversationRead,
} from '../sellerMessages';

const SELLER_NAV = [
  {
    title: 'Main',
    items: [{ id: 'overview', label: 'Overview', icon: LayoutDashboard }],
  },
  {
    title: 'Storefront',
    items: [
      { id: 'products', label: 'Products', icon: Package },
      { id: 'stock', label: 'Inventory & Stock', icon: Boxes },
      { id: 'sales', label: 'Sales & Orders', icon: ShoppingBag },
      { id: 'messages', label: 'Buyer Messages', icon: MessageSquare },
    ],
  },
];

const NAV_TITLES = {
  overview: 'Overview',
  products: 'Products',
  stock: 'Inventory & Stock',
  sales: 'Sales & Orders',
  messages: 'Buyer Messages',
};

const PRODUCT_CATEGORIES = [
  'Dog Food',
  'Cat Food',
  'Care',
  'Small Pet Food',
  'Bird Food',
  'Toys',
  'Home',
  'Feeding',
];

const EMPTY_PRODUCT = {
  id: '',
  name: '',
  category: 'Dog Food',
  description: '',
  details: '',
  packageSize: '1 kg pack',
  imageAsset: 'assets/images/pet_shop/orijen.png',
  images: [],
  price: '',
  originalPrice: '',
  stockQty: '25',
  inStock: true,
  badge: '',
};

export default function SellerDashboardPage({
  user,
  portalAccount,
  dark,
  onToggleDark,
  onSignOut,
  busy,
}) {
  const [activeTab, setActiveTab] = useState('overview');
  const [search, setSearch] = useState('');
  const [loading, setLoading] = useState(true);
  const [actionBusy, setActionBusy] = useState(false);
  const [error, setError] = useState('');
  const [notice, setNotice] = useState('');

  const [overview, setOverview] = useState(null);
  const [productsData, setProductsData] = useState(null);
  const [stockDrafts, setStockDrafts] = useState({});
  const [salesData, setSalesData] = useState(null);
  const [messagesData, setMessagesData] = useState(null);
  const [threadMessages, setThreadMessages] = useState([]);
  const [selectedBuyerUid, setSelectedBuyerUid] = useState('');
  const [replyText, setReplyText] = useState('');
  const chatWorkspaceRef = useRef(null);
  const chatLogRef = useRef(null);
  const [chatListWidth, setChatListWidth] = useState(() => {
    const saved = Number(localStorage.getItem('seller-chat-list-width'));
    return Number.isFinite(saved) && saved >= 240 ? saved : 320;
  });
  const firestoreShopId =
    portalAccount?.shopId || overview?.shop?.id || productsData?.shopId || '';

  const [formOpen, setFormOpen] = useState(false);
  const [formState, setFormState] = useState(EMPTY_PRODUCT);

  const loadTab = useCallback(
    async (tab = activeTab) => {
      setLoading(true);
      setError('');
      try {
        if (tab === 'overview') {
          setOverview(await fetchSellerOverview(user));
        } else if (tab === 'products' || tab === 'stock') {
          const res = await fetchSellerProducts(user);
          setProductsData(res);
          const drafts = {};
          for (const p of res.products || []) {
            drafts[p.id] = String(p.stockQty ?? (p.inStock ? 25 : 0));
          }
          setStockDrafts(drafts);
        } else if (tab === 'sales') {
          setSalesData(await fetchSellerSales(user));
        }
      } catch (err) {
        setError(err.message || 'Could not load seller data.');
      } finally {
        setLoading(false);
      }
    },
    [activeTab, user]
  );

  useEffect(() => {
    loadTab(activeTab);
  }, [activeTab, loadTab]);

  useEffect(() => {
    const shopId = firestoreShopId;
    if (activeTab !== 'messages') return undefined;
    if (!shopId) {
      setLoading(false);
      setError('Could not determine the shop assigned to this seller account.');
      return undefined;
    }
    setLoading(true);
    let cancelled = false;
    let stopListening;
    hasActiveShopMembership(shopId, user.uid).then((membership) => {
      if (cancelled) return;
      if (!membership.exists || membership.active !== true) {
        setLoading(false);
        setError(
          `Firestore check (${membership.projectId}, default database): ` +
          `membership exists=${membership.exists}, active=${String(membership.active)} ` +
          `(${membership.activeType}) at shops/${shopId}/members/${user.uid}.`,
        );
        return;
      }
      stopListening = watchSellerConversations(shopId, (threads) => {
        setMessagesData({ threads });
        setSelectedBuyerUid((selected) =>
          threads.some((thread) => thread.buyerUid === selected)
            ? selected
            : threads[0]?.buyerUid || ''
        );
        setLoading(false);
        setError('');
      }, (err) => {
        setLoading(false);
        setError(`${err.message || 'Could not listen for buyer messages.'} (shop ${shopId})`);
      });
    }).catch((err) => {
      if (cancelled) return;
      setLoading(false);
      setError(`Could not verify chat membership for shop ${shopId}: ${err.message || 'Permission denied.'}`);
    });
    return () => {
      cancelled = true;
      stopListening?.();
    };
  }, [activeTab, firestoreShopId, user.uid]);

  useEffect(() => {
    const shopId = firestoreShopId;
    if (activeTab !== 'messages' || !selectedBuyerUid) {
      setThreadMessages([]);
      return undefined;
    }
    return watchSellerConversationMessages(shopId, selectedBuyerUid, setThreadMessages, (err) => {
      setError(err.message || 'Could not load this conversation.');
    });
  }, [activeTab, firestoreShopId, selectedBuyerUid]);

  useEffect(() => {
    if (activeTab !== 'messages' || !selectedBuyerUid || !firestoreShopId) return;
    markSellerConversationRead(firestoreShopId, selectedBuyerUid).catch(() => {});
  }, [activeTab, firestoreShopId, selectedBuyerUid]);

  useEffect(() => {
    const log = chatLogRef.current;
    if (log) log.scrollTo({ top: log.scrollHeight, behavior: 'smooth' });
  }, [threadMessages]);

  useEffect(() => {
    localStorage.setItem('seller-chat-list-width', String(chatListWidth));
  }, [chatListWidth]);

  async function handleSaveProduct(e) {
    e.preventDefault();
    setActionBusy(true);
    setError('');
    try {
      await saveSellerProduct(user, {
        ...formState,
        price: Number(formState.price),
        originalPrice: Number(formState.originalPrice || formState.price),
        stockQty: Number(formState.stockQty || 0),
      });
      setFormOpen(false);
      setFormState(EMPTY_PRODUCT);
      setNotice(formState.id ? 'Product updated in D1.' : 'Product added to your shop in D1.');
      await loadTab('products');
    } catch (err) {
      setError(err.message || 'Could not save product.');
    } finally {
      setActionBusy(false);
    }
  }

  async function handleProductPhotos(files) {
    const chosen = Array.from(files || []);
    if (chosen.length === 0) return;
    const remaining = 5 - (formState.images || []).length;
    if (chosen.length > remaining) {
      setError(`You can add up to 5 photos. ${remaining} photo slot${remaining === 1 ? '' : 's'} left.`);
      return;
    }
    const maxBytes = 200 * 1024;
    const supported = new Set(['image/jpeg', 'image/png', 'image/webp', 'image/gif']);
    const encoded = [];
    for (const file of chosen) {
      if (!supported.has(file.type)) {
        setError(`${file.name} is not a supported photo. Choose JPG, PNG, WEBP, or GIF.`);
        return;
      }
      if (file.size > maxBytes) {
        setError(`${file.name} is larger than 200 KB. Choose a smaller photo.`);
        return;
      }
      encoded.push(await new Promise((resolve, reject) => {
        const reader = new FileReader();
        reader.onload = () => resolve(String(reader.result));
        reader.onerror = () => reject(new Error(`Could not read ${file.name}.`));
        reader.readAsDataURL(file);
      }));
    }
    setError('');
    setFormState((s) => ({ ...s, images: [...(s.images || []), ...encoded] }));
  }

  async function handleDeleteProduct(product) {
    setActionBusy(true);
    setError('');
    try {
      await deleteSellerProduct(user, product.id);
      setNotice(`Removed "${product.name}".`);
      await loadTab('products');
    } catch (err) {
      setError(err.message || 'Could not delete product.');
    } finally {
      setActionBusy(false);
    }
  }

  async function handleUpdateStock(product, qtyValue, forceInStock) {
    const qty = Math.max(0, Math.round(Number(qtyValue) || 0));
    const inStock = forceInStock !== undefined ? forceInStock : qty > 0;
    setActionBusy(true);
    setError('');
    try {
      await updateSellerStock(user, {
        id: product.id,
        stockQty: inStock ? qty : 0,
        inStock,
      });
      setNotice(`Updated stock for "${product.name}".`);
      await loadTab('stock');
    } catch (err) {
      setError(err.message || 'Could not update stock.');
    } finally {
      setActionBusy(false);
    }
  }

  async function handleOrderStatusChange(orderId, status) {
    setActionBusy(true);
    setError('');
    try {
      await updateSellerOrderStatus(user, { orderId, status });
      setNotice(`Order #${orderId} updated to ${status}.`);
      await loadTab('sales');
    } catch (err) {
      setError(err.message || 'Could not update order status.');
    } finally {
      setActionBusy(false);
    }
  }

  async function handleSendReply(e) {
    e.preventDefault();
    if (!selectedBuyerUid || !replyText.trim()) return;
    setActionBusy(true);
    setError('');
    try {
      await sendSellerMessage({
        shopId: firestoreShopId,
        buyerUid: selectedBuyerUid,
        user,
        text: replyText.trim(),
      });
      setReplyText('');
    } catch (err) {
      setError(err.message || 'Could not send reply.');
    } finally {
      setActionBusy(false);
    }
  }

  function resizeChatList(event) {
    const bounds = chatWorkspaceRef.current?.getBoundingClientRect();
    if (!bounds) return;
    const maxWidth = Math.max(280, bounds.width - 360);
    setChatListWidth(Math.max(240, Math.min(maxWidth, event.clientX - bounds.left)));
  }

  const q = search.trim().toLowerCase();

  return (
    <DashboardShell
      roleLabel="Seller Portal"
      pageTitle={NAV_TITLES[activeTab] || 'Overview'}
      isAdmin={false}
      dark={dark}
      onToggleDark={onToggleDark}
      userEmail={portalAccount?.email || user.email}
      userName={portalAccount?.displayName || user.displayName}
      navSections={SELLER_NAV}
      activeNavId={activeTab}
      onSelectNav={(item) => {
        setActiveTab(item.id);
        setNotice('');
        setError('');
      }}
      onSignOut={onSignOut}
      busy={busy}
      searchQuery={search}
      onSearchChange={setSearch}
    >
      <div className="sf-page-head">
        <div>
          <h1>{NAV_TITLES[activeTab]}</h1>
          <p>
            {activeTab === 'overview' &&
              'Live product, stock, sales, review, and message summary for your Goodies store.'}
            {activeTab === 'products' &&
              'Add, edit, or remove products in your Goodies catalog.'}
            {activeTab === 'stock' &&
              'Update stock quantities and availability in real time.'}
            {activeTab === 'sales' &&
              'Track shop orders, revenue, and update delivery status.'}
            {activeTab === 'messages' &&
              'Respond to buyer inquiries from the Daily Tail app.'}
          </p>
        </div>
        <div className="sf-btn-group">
          {activeTab === 'products' && (
            <button
              type="button"
              className="sf-refresh-btn"
              style={{ background: 'var(--dt-blue)', color: '#2b3440', borderColor: 'transparent' }}
              onClick={() => {
                setFormState(EMPTY_PRODUCT);
                setFormOpen(true);
              }}
            >
              <Plus size={15} />
              Add Product
            </button>
          )}
          <button
            type="button"
            className="sf-refresh-btn"
            onClick={() => loadTab(activeTab)}
            disabled={loading || actionBusy}
          >
            <RefreshCw size={15} className={loading ? 'sf-spin' : ''} />
            Refresh
          </button>
        </div>
      </div>

      {notice && (
        <div className="sf-banner info">
          <span>{notice}</span>
          <button type="button" onClick={() => setNotice('')}>
            Dismiss
          </button>
        </div>
      )}

      {error && <div className="sf-banner error">{error}</div>}

      {/* 1. OVERVIEW TAB */}
      {activeTab === 'overview' && (() => {
        const shop = overview?.shop || {};
        const metrics = overview?.metrics || {};
        const categories = overview?.categories || [];
        const maxCategoryCount = Math.max(1, ...categories.map((c) => c.count));
        const products = (overview?.products || []).filter(
          (p) =>
            !q ||
            p.name.toLowerCase().includes(q) ||
            p.category.toLowerCase().includes(q)
        );

        return (
          <>
            <section className="sf-kpi-grid">
              <div className="sf-kpi-card">
                <div className="sf-kpi-top">
                  <span className="sf-kpi-label">Shop Sales</span>
                  <span className="sf-kpi-icon blue">
                    <ShoppingBag size={18} />
                  </span>
                </div>
                <div className="sf-kpi-value">
                  {loading ? '—' : `₱${Number(metrics.totalSales ?? 0).toFixed(2)}`}
                </div>
                <div className="sf-kpi-sub">{metrics.totalOrders ?? 0} total orders</div>
              </div>

              <div className="sf-kpi-card">
                <div className="sf-kpi-top">
                  <span className="sf-kpi-label">Shop Products</span>
                  <span className="sf-kpi-icon sand">
                    <TrendingUp size={18} />
                  </span>
                </div>
                <div className="sf-kpi-value">{loading ? '—' : metrics.totalProducts ?? 0}</div>
                <div className="sf-kpi-sub">
                  {metrics.inStockProducts ?? 0} in stock · {metrics.outOfStockProducts ?? 0} sold out
                </div>
              </div>

              <div className="sf-kpi-card">
                <div className="sf-kpi-top">
                  <span className="sf-kpi-label">Store Rating</span>
                  <span className="sf-kpi-icon peach">
                    <Star size={18} />
                  </span>
                </div>
                <div className="sf-kpi-value">
                  {loading ? '—' : metrics.avgRating > 0 ? metrics.avgRating.toFixed(1) : '—'}
                </div>
                <div className="sf-kpi-sub">{metrics.totalReviews ?? 0} customer reviews</div>
              </div>

              <div className="sf-kpi-card">
                <div className="sf-kpi-top">
                  <span className="sf-kpi-label">Buyer Messages</span>
                  <span className="sf-kpi-icon pink">
                    <MessageSquare size={18} />
                  </span>
                </div>
                <div className="sf-kpi-value">{loading ? '—' : metrics.totalMessages ?? 0}</div>
                <div className="sf-kpi-sub">Inquiries logged in D1</div>
              </div>
            </section>

            <section className="sf-grid-2">
              <div className="sf-panel">
                <div className="sf-panel-head">
                  <h2>Products by Category</h2>
                  <p>Breakdown of your listed Goodies items</p>
                </div>
                {categories.length === 0 ? (
                  <div className="sf-empty">No products in this shop yet.</div>
                ) : (
                  <div className="sf-bars">
                    {categories.map((cat) => (
                      <div key={cat.name} className="sf-bar-row">
                        <div className="sf-bar-meta">
                          <span>{cat.name}</span>
                          <strong>{cat.count}</strong>
                        </div>
                        <div className="sf-bar-track">
                          <div
                            className="sf-bar-fill"
                            style={{ width: `${Math.round((cat.count / maxCategoryCount) * 100)}%` }}
                          />
                        </div>
                      </div>
                    ))}
                  </div>
                )}
              </div>

              <div className="sf-panel">
                <div className="sf-panel-head">
                  <h2>Store Profile</h2>
                  <p>Linked Goodies shop record</p>
                </div>
                <div className="sf-store-box">
                  <span className="sf-table-badge">{shop.badge || 'SELLER'}</span>
                  <h3>{shop.name || 'Daily Tail Pet Haven'}</h3>
                  <p className="sf-muted-line">{shop.location || 'Metro Manila, PH'}</p>
                  {shop.description && <p className="sf-store-desc">{shop.description}</p>}
                </div>
              </div>
            </section>

            <section className="sf-panel">
              <div className="sf-panel-head">
                <h2>Shop Inventory Snapshot</h2>
                <p>Live products and stock status for {shop.name || 'your shop'}</p>
              </div>
              <div className="sf-table-wrap">
                <table className="sf-table">
                  <thead>
                    <tr>
                      <th>Product</th>
                      <th>Category</th>
                      <th>Price</th>
                      <th>Stock</th>
                      <th>Reviews</th>
                      <th>Rating</th>
                    </tr>
                  </thead>
                  <tbody>
                    {products.map((item) => (
                      <tr key={item.id}>
                        <td>
                          <div className="sf-table-primary">{item.name}</div>
                          {item.badge && <span className="sf-table-badge">{item.badge}</span>}
                        </td>
                        <td>{item.category}</td>
                        <td>{item.price > 0 ? `₱${item.price.toFixed(2)}` : '—'}</td>
                        <td>
                          <span className={`sf-stock-pill ${item.inStock ? 'in' : 'out'}`}>
                            {item.inStock ? `In Stock (${item.stockQty ?? 25})` : 'Sold Out'}
                          </span>
                        </td>
                        <td>{item.reviewCount}</td>
                        <td>
                          <span className="sf-rating">
                            <Star size={13} />
                            {item.avgRating > 0 ? item.avgRating.toFixed(1) : '—'}
                          </span>
                        </td>
                      </tr>
                    ))}
                    {products.length === 0 && !loading && (
                      <tr>
                        <td colSpan={6} className="sf-empty">No matching products found.</td>
                      </tr>
                    )}
                  </tbody>
                </table>
              </div>
            </section>
          </>
        );
      })()}

      {/* 2. PRODUCTS TAB */}
      {activeTab === 'products' && (() => {
        const products = (productsData?.products || []).filter(
          (p) =>
            !q ||
            p.name.toLowerCase().includes(q) ||
            p.category.toLowerCase().includes(q)
        );
        return (
          <section className="sf-panel">
            <div className="sf-panel-head">
              <h2>{productsData?.shopName || 'Your Shop'} Products ({products.length})</h2>
              <p>Changes sync directly to the Daily Tail Goodies catalog in D1</p>
            </div>
            <div className="sf-table-wrap">
              <table className="sf-table">
                <thead>
                  <tr>
                    <th>Product</th>
                    <th>Category</th>
                    <th>Size</th>
                    <th>Price</th>
                    <th>Status</th>
                    <th>Actions</th>
                  </tr>
                </thead>
                <tbody>
                  {products.map((p) => (
                    <tr key={p.id}>
                      <td>
                        <div className="sf-table-primary">{p.name}</div>
                        <span style={{ fontSize: 11.5, color: 'var(--dt-muted)' }}>
                          {p.description}
                        </span>
                      </td>
                      <td>{p.category}</td>
                      <td>{p.packageSize}</td>
                      <td><strong>₱{Number(p.price).toFixed(2)}</strong></td>
                      <td>
                        <span className={`sf-stock-pill ${p.inStock ? 'in' : 'out'}`}>
                          {p.inStock ? `In Stock (${p.stockQty})` : 'Sold Out'}
                        </span>
                      </td>
                      <td>
                        <div className="sf-btn-group">
                          <button
                            type="button"
                            className="sf-action-btn"
                            onClick={() => {
                              setFormState({
                                id: p.id,
                                name: p.name,
                                category: p.category,
                                description: p.description,
                                details: p.details,
                                packageSize: p.packageSize,
                                imageAsset: p.imageAsset,
                                images: p.images || [],
                                price: String(p.price),
                                originalPrice: String(p.originalPrice),
                                stockQty: String(p.stockQty),
                                inStock: p.inStock,
                                badge: p.badge || '',
                              });
                              setFormOpen(true);
                            }}
                          >
                            <Edit3 size={13} />
                            Edit
                          </button>
                          <button
                            type="button"
                            className="sf-action-btn reject"
                            disabled={actionBusy || String(stockDrafts[p.id] ?? p.stockQty) === String(p.stockQty)}
                            onClick={() => handleDeleteProduct(p)}
                          >
                            <Trash2 size={13} />
                          </button>
                        </div>
                      </td>
                    </tr>
                  ))}
                  {products.length === 0 && !loading && (
                    <tr><td colSpan={6} className="sf-empty">No products yet. Click Add Product above.</td></tr>
                  )}
                </tbody>
              </table>
            </div>
          </section>
        );
      })()}

      {/* 3. INVENTORY & STOCK TAB */}
      {activeTab === 'stock' && (() => {
        const products = (productsData?.products || []).filter(
          (p) =>
            !q ||
            p.name.toLowerCase().includes(q) ||
            p.category.toLowerCase().includes(q)
        );
        return (
          <section className="sf-panel">
            <div className="sf-panel-head">
              <h2>Inventory &amp; Stock Control</h2>
              <p>Adjust stock counts or toggle Sold Out / In Stock for each item</p>
            </div>
            <div className="sf-table-wrap">
              <table className="sf-table">
                <thead>
                  <tr>
                    <th>Product</th>
                    <th>Category</th>
                    <th>Status</th>
                    <th>Stock Qty</th>
                    <th>Update</th>
                  </tr>
                </thead>
                <tbody>
                  {products.map((p) => (
                    <tr key={p.id}>
                      <td className="sf-table-primary">{p.name}</td>
                      <td>{p.category}</td>
                      <td>
                        <span className={`sf-stock-pill ${p.stockQty <= 8 ? 'low' : p.inStock ? 'in' : 'out'}`}>
                          {p.stockQty <= 8 && p.inStock ? `Low stock · ${p.stockQty}` : p.inStock ? 'In Stock' : 'Sold Out'}
                        </span>
                      </td>
                      <td>
                        <input
                          type="number"
                          min="0"
                          className="sf-select"
                          style={{ width: 90 }}
                          value={stockDrafts[p.id] ?? String(p.stockQty)}
                          onChange={(e) =>
                            setStockDrafts((prev) => ({ ...prev, [p.id]: e.target.value }))
                          }
                        />
                      </td>
                      <td>
                        <div className="sf-btn-group">
                          <button
                            type="button"
                            className="sf-action-btn approve"
                            disabled={actionBusy || String(stockDrafts[p.id] ?? p.stockQty) === String(p.stockQty)}
                            onClick={() => handleUpdateStock(p, stockDrafts[p.id])}
                          >
                            Save Qty
                          </button>
                          {String(stockDrafts[p.id] ?? p.stockQty) !== String(p.stockQty) && (
                            <button
                              type="button"
                              className="sf-action-btn"
                              disabled={actionBusy}
                              onClick={() => setStockDrafts((prev) => ({ ...prev, [p.id]: String(p.stockQty) }))}
                            >Cancel</button>
                          )}
                          <button
                            type="button"
                            className="sf-action-btn"
                            disabled={actionBusy}
                            onClick={() =>
                              handleUpdateStock(p, p.inStock ? 0 : 25, !p.inStock)
                            }
                          >
                            {p.inStock ? 'Mark Sold Out' : 'Restock'}
                          </button>
                        </div>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </section>
        );
      })()}

      {/* 4. SALES & ORDERS TAB */}
      {activeTab === 'sales' && (() => {
        const summary = salesData?.summary || {};
        const orders = (salesData?.orders || []).filter(
          (o) =>
            !q ||
            o.id.toLowerCase().includes(q) ||
            o.buyerName.toLowerCase().includes(q) ||
            o.buyerEmail.toLowerCase().includes(q)
        );
        return (
          <>
            <section className="sf-kpi-grid">
              <div className="sf-kpi-card">
                <div className="sf-kpi-top">
                  <span className="sf-kpi-label">Shop Revenue</span>
                  <span className="sf-kpi-icon blue"><ShoppingBag size={18} /></span>
                </div>
                <div className="sf-kpi-value">
                  {loading ? '—' : `₱${Number(summary.totalRevenue ?? 0).toFixed(2)}`}
                </div>
                <div className="sf-kpi-sub">Total sales for your shop</div>
              </div>
              <div className="sf-kpi-card">
                <div className="sf-kpi-top">
                  <span className="sf-kpi-label">Total Orders</span>
                  <span className="sf-kpi-icon sand"><Package size={18} /></span>
                </div>
                <div className="sf-kpi-value">{loading ? '—' : summary.totalOrders ?? 0}</div>
                <div className="sf-kpi-sub">Placed in Goodies</div>
              </div>
              <div className="sf-kpi-card">
                <div className="sf-kpi-top">
                  <span className="sf-kpi-label">Processing</span>
                  <span className="sf-kpi-icon peach"><TrendingUp size={18} /></span>
                </div>
                <div className="sf-kpi-value">{loading ? '—' : summary.processingCount ?? 0}</div>
                <div className="sf-kpi-sub">{summary.deliveringCount ?? 0} out for delivery</div>
              </div>
              <div className="sf-kpi-card">
                <div className="sf-kpi-top">
                  <span className="sf-kpi-label">Delivered</span>
                  <span className="sf-kpi-icon pink"><Star size={18} /></span>
                </div>
                <div className="sf-kpi-value">{loading ? '—' : summary.deliveredCount ?? 0}</div>
                <div className="sf-kpi-sub">Completed orders</div>
              </div>
            </section>

            <section className="sf-panel">
              <div className="sf-panel-head">
                <h2>Shop Orders</h2>
                <p>Update fulfillment status as orders are packed and delivered</p>
              </div>
              <div className="sf-table-wrap">
                <table className="sf-table">
                  <thead>
                    <tr>
                      <th>Order</th>
                      <th>Buyer</th>
                      <th>Address</th>
                      <th>Total</th>
                      <th>Payment</th>
                      <th>Status</th>
                    </tr>
                  </thead>
                  <tbody>
                    {orders.map((o) => (
                      <tr key={o.id}>
                        <td>
                          <div className="sf-table-primary">#{o.id}</div>
                          <span style={{ fontSize: 11, color: 'var(--dt-muted)' }}>
                            {o.itemCount} items · {new Date(o.createdAt).toLocaleDateString()}
                          </span>
                        </td>
                        <td>{o.buyerName || o.buyerEmail || 'Buyer'}</td>
                        <td>{o.deliveryAddress || '—'}</td>
                        <td><strong>₱{Number(o.totalAmount).toFixed(2)}</strong></td>
                        <td>{o.paymentMethod || '—'}</td>
                        <td>
                          <div className="sf-btn-group">
                            <span className={`sf-stock-pill ${['successful_delivery'].includes(o.status) ? 'in' : ['unsuccessful_delivery','cancelled'].includes(o.status) ? 'out' : 'low'}`}>{String(o.status).replaceAll('_', ' ').replace(/^./, (c) => c.toUpperCase())}</span>
                            {({ processing: 'confirmed', confirmed: 'packed', packed: 'shipped' })[o.status] && (o.paymentMethod === 'Cash on Delivery' || o.paymentStatus === 'paid') && <button className="sf-action-btn approve" disabled={actionBusy} onClick={() => handleOrderStatusChange(o.id, ({ processing: 'confirmed', confirmed: 'packed', packed: 'shipped' })[o.status])}>Mark {({ processing: 'Confirmed', confirmed: 'Packed', packed: 'Shipped' })[o.status]}</button>}
                          </div>
                        </td>
                      </tr>
                    ))}
                    {orders.length === 0 && !loading && (
                      <tr><td colSpan={6} className="sf-empty">No orders for your shop yet.</td></tr>
                    )}
                  </tbody>
                </table>
              </div>
            </section>
          </>
        );
      })()}

      {/* 5. BUYER MESSAGES TAB */}
      {activeTab === 'messages' && (() => {
        const threads = messagesData?.threads || [];
        const activeThread = threads.find((t) => t.buyerUid === selectedBuyerUid) || threads[0];

        return (
          <section
            className="sf-chat-workspace"
            ref={chatWorkspaceRef}
            style={{ '--sf-chat-list-width': `${chatListWidth}px` }}
          >
            <div className="sf-panel">
              <div className="sf-panel-head">
                <h2 style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                  Buyer Conversations
                  <span className="sf-unread-indicator" title={`${(messagesData?.threads || []).filter((t) => Number(t.sellerUnreadCount) > 0).length} unread conversations`}>
                    <Bell size={15} />
                    {(messagesData?.threads || []).filter((t) => Number(t.sellerUnreadCount) > 0).length}
                  </span>
                </h2>
                <p>Messages sent to your shop in Goodies</p>
              </div>
              {threads.length === 0 ? (
                <div className="sf-empty">No buyer messages yet.</div>
              ) : (
                <div className="sf-activity-list">
                  {threads.map((t) => {
                    const lastText = t.lastMessage || '';
                    const selected = activeThread?.buyerUid === t.buyerUid;
                    return (
                      <button
                        key={t.buyerUid}
                        type="button"
                        className={`sf-nav-item ${selected ? 'active' : ''}`}
                        onClick={() => setSelectedBuyerUid(t.buyerUid)}
                      >
                        <MessageSquare size={16} />
                        <div className="sf-activity-body" style={{ flex: 1, textAlign: 'left' }}>
                          <strong>{t.buyerName}</strong>
                          <span>{lastText}</span>
                          <time>{t.lastMessageAt ? new Date(t.lastMessageAt).toLocaleString() : ''}</time>
                          {Number(t.sellerUnreadCount) > 0 && <b className="sf-unread-count">{t.sellerUnreadCount}</b>}
                        </div>
                      </button>
                    );
                  })}
                </div>
              )}
            </div>

            <div
              className="sf-chat-resizer"
              role="separator"
              aria-label="Resize conversation list"
              aria-orientation="vertical"
              aria-valuenow={chatListWidth}
              tabIndex={0}
              onPointerDown={(event) => {
                event.currentTarget.setPointerCapture(event.pointerId);
                resizeChatList(event);
              }}
              onPointerMove={(event) => {
                if (event.buttons === 1) resizeChatList(event);
              }}
              onKeyDown={(event) => {
                if (event.key === 'ArrowLeft') setChatListWidth((width) => Math.max(240, width - 20));
                if (event.key === 'ArrowRight') setChatListWidth((width) => width + 20);
              }}
            />

            <div className="sf-panel sf-chat-thread-panel">
              <div className="sf-panel-head">
                <h2>{activeThread ? activeThread.buyerName : 'Conversation'}</h2>
                <p>{activeThread ? activeThread.buyerEmail || activeThread.buyerUid : 'Select a buyer thread'}</p>
              </div>
              {!activeThread ? (
                <div className="sf-empty">Select a buyer conversation to reply.</div>
              ) : (
                <>
                  <div className="sf-chat-log" ref={chatLogRef}>
                    {threadMessages.map((m) => (
                      <div
                        key={m.id}
                        className={`sf-chat-bubble ${m.senderRole === 'shop' ? 'shop' : 'buyer'}`}
                      >
                        <div>{m.text}</div>
                        <span>{new Date(m.createdAt).toLocaleTimeString()}</span>
                      </div>
                    ))}
                  </div>
                  <form className="sf-chat-form" onSubmit={handleSendReply}>
                    <input
                      type="text"
                      className="dt-input"
                      style={{ paddingLeft: 14 }}
                      placeholder="Write a reply to the buyer..."
                      value={replyText}
                      onChange={(e) => setReplyText(e.target.value)}
                    />
                    <button
                      type="submit"
                      className="sf-action-btn approve"
                      style={{ padding: '10px 14px' }}
                      disabled={actionBusy}
                    >
                      <Send size={14} />
                      Reply
                    </button>
                  </form>
                </>
              )}
            </div>
          </section>
        );
      })()}

      {/* ADD / EDIT PRODUCT MODAL */}
      {formOpen && (
        <div className="dt-modal-backdrop" role="dialog" aria-modal="true">
          <div className="dt-modal" style={{ maxWidth: 500, maxHeight: '90vh', overflowY: 'auto' }}>
            <h2 style={{ margin: '0 0 14px', fontSize: 18, fontWeight: 800 }}>
              {formState.id ? 'Edit Product' : 'Add New Product'}
            </h2>
            <form onSubmit={handleSaveProduct}>
              <div className="dt-field">
                <label className="dt-label">Product Name</label>
                <input
                  type="text"
                  className="dt-input"
                  style={{ paddingLeft: 14 }}
                  required
                  value={formState.name}
                  onChange={(e) => setFormState((s) => ({ ...s, name: e.target.value }))}
                />
              </div>
              <div className="dt-field">
                <label className="dt-label">Product Photos (up to 5, 200 KB each)</label>
                <input
                  type="file"
                  accept="image/jpeg,image/png,image/webp,image/gif"
                  multiple
                  disabled={(formState.images || []).length >= 5 || actionBusy}
                  onChange={(e) => {
                    handleProductPhotos(e.target.files).catch((err) => setError(err.message));
                    e.target.value = '';
                  }}
                />
                <div style={{ display: 'flex', flexWrap: 'wrap', gap: 10, marginTop: 10 }}>
                  {(formState.images || []).map((photo, index) => (
                    <div key={`${index}-${photo.slice(-16)}`} style={{ position: 'relative' }}>
                      <img
                        src={photo}
                        alt={`Product photo ${index + 1}`}
                        style={{ width: 76, height: 76, objectFit: 'cover', borderRadius: 10, border: '1px solid #d9e0e7' }}
                      />
                      <button
                        type="button"
                        aria-label={`Remove photo ${index + 1}`}
                        className="sf-action-btn reject"
                        style={{ position: 'absolute', top: -7, right: -7, padding: 3 }}
                        onClick={() => setFormState((s) => ({ ...s, images: s.images.filter((_, i) => i !== index) }))}
                      >
                        <Trash2 size={12} />
                      </button>
                    </div>
                  ))}
                  {(formState.images || []).length < 5 && (
                    <label className="sf-action-btn" style={{ minWidth: 76, height: 76, justifyContent: 'center', cursor: 'pointer' }}>
                      <ImagePlus size={20} />
                      <input
                        type="file"
                        accept="image/jpeg,image/png,image/webp,image/gif"
                        multiple
                        hidden
                        onChange={(e) => {
                          handleProductPhotos(e.target.files).catch((err) => setError(err.message));
                          e.target.value = '';
                        }}
                      />
                    </label>
                  )}
                </div>
                <small style={{ color: 'var(--dt-muted)' }}>
                  {(formState.images || []).length}/5 photos · JPG, PNG, WEBP, or GIF
                </small>
              </div>
              <div className="sf-form-row">
                <div className="dt-field">
                  <label className="dt-label">Category</label>
                  <select
                    className="dt-input"
                    style={{ paddingLeft: 12 }}
                    value={formState.category}
                    onChange={(e) => setFormState((s) => ({ ...s, category: e.target.value }))}
                  >
                    {PRODUCT_CATEGORIES.map((c) => (
                      <option key={c} value={c}>{c}</option>
                    ))}
                  </select>
                </div>
                <div className="dt-field">
                  <label className="dt-label">Package Size</label>
                  <input
                    type="text"
                    className="dt-input"
                    style={{ paddingLeft: 14 }}
                    value={formState.packageSize}
                    onChange={(e) => setFormState((s) => ({ ...s, packageSize: e.target.value }))}
                  />
                </div>
              </div>
              <div className="sf-form-row">
                <div className="dt-field">
                  <label className="dt-label">Price (₱)</label>
                  <input
                    type="number"
                    step="0.01"
                    min="1"
                    required
                    className="dt-input"
                    style={{ paddingLeft: 14 }}
                    value={formState.price}
                    onChange={(e) => setFormState((s) => ({ ...s, price: e.target.value }))}
                  />
                </div>
                <div className="dt-field">
                  <label className="dt-label">Stock Qty</label>
                  <input
                    type="number"
                    min="0"
                    className="dt-input"
                    style={{ paddingLeft: 14 }}
                    value={formState.stockQty}
                    onChange={(e) => setFormState((s) => ({ ...s, stockQty: e.target.value }))}
                  />
                </div>
              </div>
              <div className="dt-field">
                <label className="dt-label">Short Description</label>
                <input
                  type="text"
                  className="dt-input"
                  style={{ paddingLeft: 14 }}
                  value={formState.description}
                  onChange={(e) => setFormState((s) => ({ ...s, description: e.target.value }))}
                />
              </div>
              <div className="dt-field">
                <label className="dt-label">Badge (optional)</label>
                <input
                  type="text"
                  className="dt-input"
                  style={{ paddingLeft: 14 }}
                  placeholder="e.g. BEST VALUE, NEW"
                  value={formState.badge}
                  onChange={(e) => setFormState((s) => ({ ...s, badge: e.target.value }))}
                />
              </div>
              <div style={{ display: 'flex', gap: 10, justifyContent: 'flex-end', marginTop: 14 }}>
                <button
                  type="button"
                  className="dt-link-btn"
                  onClick={() => setFormOpen(false)}
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  className="dt-primary-btn"
                  style={{ width: 'auto', padding: '10px 18px' }}
                  disabled={actionBusy}
                >
                  {actionBusy ? 'Saving...' : 'Save Product'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </DashboardShell>
  );
}
