import { useCallback, useEffect, useState } from 'react';
import {
  Activity,
  BarChart3,
  CheckCircle2,
  ClipboardCheck,
  LayoutDashboard,
  Package,
  RefreshCw,
  ShoppingBag,
  Star,
  Store,
  Truck,
  Users,
  XCircle,
} from 'lucide-react';
import DashboardShell from '../components/DashboardShell';
import {
  decideSellerApplication,
  fetchAdminApplications,
  fetchAdminDeliveryDrivers,
  fetchAdminOverview,
  fetchAdminSales,
  fetchAdminSellers,
  fetchAdminUsers,
  updateAdminOrderStatus,
  assignDeliveryDriver,
  registerAdminDeliveryDriver,
  updateSellerAccountStatus,
} from '../portalApi';

const ADMIN_NAV = [
  {
    title: 'Main',
    items: [{ id: 'overview', label: 'Overview', icon: LayoutDashboard }],
  },
  {
    title: 'Platform',
    items: [
      { id: 'users', label: 'Users & MAU', icon: Users },
      { id: 'sellers', label: 'Sellers Performance', icon: BarChart3 },
      { id: 'sales', label: 'Sales & Orders', icon: ShoppingBag },
      { id: 'drivers', label: 'Delivery Drivers', icon: Truck },
      { id: 'applications', label: 'Seller Applications', icon: ClipboardCheck },
    ],
  },
];

const NAV_TITLES = {
  overview: 'Overview',
  users: 'Users & MAU',
  sellers: 'Sellers Performance',
  sales: 'Sales & Orders',
  drivers: 'Delivery Drivers',
  applications: 'Seller Applications',
};

function buildRevenuePoints(rows = []) {
  const valuesByDay = new Map(rows.map((row) => [row.day, Number(row.revenue) || 0]));
  const today = new Date();
  today.setUTCHours(0, 0, 0, 0);
  return Array.from({ length: 14 }, (_, index) => {
    const date = new Date(today);
    date.setUTCDate(today.getUTCDate() - 13 + index);
    const day = date.toISOString().slice(0, 10);
    return { day, revenue: valuesByDay.get(day) ?? 0 };
  });
}

function RevenueLineChart({ rows }) {
  if (!rows.length) {
    return <div className="sf-empty">No successful-delivery revenue in the last 14 days.</div>;
  }

  const points = buildRevenuePoints(rows);
  const maxRevenue = Math.max(1, ...points.map((point) => point.revenue));
  const yMaximum = Math.ceil(maxRevenue / 100) * 100 || 100;
  const width = 680;
  const height = 250;
  const left = 68;
  const right = 18;
  const top = 20;
  const bottom = 44;
  const plotWidth = width - left - right;
  const plotHeight = height - top - bottom;
  const coordinates = points.map((point, index) => ({
    ...point,
    x: left + (index / (points.length - 1)) * plotWidth,
    y: top + plotHeight - (point.revenue / yMaximum) * plotHeight,
  }));
  const linePoints = coordinates.map(({ x, y }) => `${x},${y}`).join(' ');
  const labelIndexes = [0, 3, 6, 9, 13];

  return (
    <div className="sf-revenue-chart-wrap">
      <svg
        className="sf-revenue-chart"
        viewBox={`0 0 ${width} ${height}`}
        role="img"
        aria-label="Successful delivery revenue by day for the last 14 days"
      >
        <title>Successful delivery revenue over the last 14 days</title>
        {[0, 0.25, 0.5, 0.75, 1].map((ratio) => {
          const y = top + plotHeight * (1 - ratio);
          const value = yMaximum * ratio;
          return (
            <g key={ratio}>
              <line x1={left} x2={width - right} y1={y} y2={y} className="sf-revenue-gridline" />
              <text x={left - 10} y={y + 4} textAnchor="end" className="sf-revenue-axis-label">
                ₱{Math.round(value).toLocaleString()}
              </text>
            </g>
          );
        })}
        <polyline points={linePoints} className="sf-revenue-line" />
        {coordinates.map((point) => (
          <circle key={point.day} cx={point.x} cy={point.y} r="3.5" className="sf-revenue-point">
            <title>{point.day}: ₱{point.revenue.toFixed(2)}</title>
          </circle>
        ))}
        {labelIndexes.map((index) => {
          const point = coordinates[index];
          return (
            <text key={point.day} x={point.x} y={height - 12} textAnchor="middle" className="sf-revenue-axis-label">
              {point.day.slice(5).replace('-', '/')}
            </text>
          );
        })}
      </svg>
    </div>
  );
}

export default function AdminDashboardPage({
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
  const [assigningOrder, setAssigningOrder] = useState(null);
  const [driverUid, setDriverUid] = useState('');
  const [driverName, setDriverName] = useState('');
  const [driverPhoto, setDriverPhoto] = useState('');
  const [driverPage, setDriverPage] = useState(0);
  const [newDriver, setNewDriver] = useState({ uid: '', displayName: '', email: '', photoUrl: '', photoData: '' });

  const [overview, setOverview] = useState(null);
  const [usersData, setUsersData] = useState(null);
  const [sellersData, setSellersData] = useState(null);
  const [salesData, setSalesData] = useState(null);
  const [appsData, setAppsData] = useState(null);
  const [driversData, setDriversData] = useState(null);

  const loadTab = useCallback(
    async (tab = activeTab) => {
      setLoading(true);
      setError('');
      try {
        if (tab === 'overview') {
          setOverview(await fetchAdminOverview(user));
        } else if (tab === 'users') {
          setUsersData(await fetchAdminUsers(user));
        } else if (tab === 'sellers') {
          setSellersData(await fetchAdminSellers(user));
        } else if (tab === 'sales') {
          const [sales, driverList] = await Promise.all([fetchAdminSales(user), fetchAdminDeliveryDrivers(user)]);
          setSalesData(sales);
          setDriversData(driverList);
        } else if (tab === 'drivers') {
          setDriversData(await fetchAdminDeliveryDrivers(user));
        } else if (tab === 'applications') {
          setAppsData(await fetchAdminApplications(user));
        }
      } catch (err) {
        setError(err.message || 'Could not load admin data.');
      } finally {
        setLoading(false);
      }
    },
    [activeTab, user]
  );

  useEffect(() => {
    loadTab(activeTab);
  }, [activeTab, loadTab]);

  async function handleToggleSellerStatus(acc) {
    const nextStatus = acc.status === 'suspended' ? 'active' : 'suspended';
    setActionBusy(true);
    setError('');
    try {
      await updateSellerAccountStatus(user, { uid: acc.uid, status: nextStatus });
      setNotice(`Seller ${acc.email} marked as ${nextStatus}.`);
      await loadTab('sellers');
    } catch (err) {
      setError(err.message || 'Could not update seller status.');
    } finally {
      setActionBusy(false);
    }
  }

  async function handleOrderStatusChange(orderId, status) {
    setActionBusy(true);
    setError('');
    try {
      await updateAdminOrderStatus(user, { orderId, status });
      setNotice(`Order #${orderId} updated to ${status}.`);
      await loadTab('sales');
    } catch (err) {
      setError(err.message || 'Could not update order status.');
    } finally {
      setActionBusy(false);
    }
  }

  async function handleAssignDriver() {
    if (!assigningOrder || !driverUid.trim()) return;
    setActionBusy(true);
    setError('');
    try {
      await assignDeliveryDriver(user, { orderId: assigningOrder.id, driverUid: driverUid.trim(), driverName: driverName.trim() || 'Delivery rider' });
      setNotice(`Rider assigned to order #${assigningOrder.id}.`);
      setAssigningOrder(null);
      setDriverUid('');
      setDriverName('');
      setDriverPhoto('');
      await loadTab('sales');
    } catch (err) {
      setError(err.message || 'Could not assign rider.');
    } finally {
      setActionBusy(false);
    }
  }

  async function handleRegisterDriver(event) {
    event.preventDefault();
    setActionBusy(true);
    setError('');
    try {
      await registerAdminDeliveryDriver(user, newDriver);
      setNewDriver({ uid: '', displayName: '', email: '', photoUrl: '', photoData: '' });
      setNotice(`Added ${newDriver.displayName} to the delivery driver roster.`);
      await loadTab('drivers');
    } catch (err) {
      setError(err.message || 'Could not register driver.');
    } finally {
      setActionBusy(false);
    }
  }

  function handleDriverPhotoFile(event) {
    const input = event.currentTarget;
    const file = input.files?.[0];
    if (!file) return;
    if (!['image/jpeg', 'image/png', 'image/webp'].includes(file.type)) {
      setError('Choose a JPG, PNG, or WebP photo.');
      input.value = '';
      return;
    }
    if (file.size > 500 * 1024) {
      setError('Driver photos must be 500 KB or smaller.');
      input.value = '';
      return;
    }
    const reader = new FileReader();
    reader.onload = () => {
      setError('');
      setNewDriver((current) => ({ ...current, photoUrl: '', photoData: String(reader.result || '') }));
    };
    reader.onerror = () => setError('Could not read that photo. Please try another image.');
    reader.readAsDataURL(file);
  }

  async function handleApplicationDecision(applicationId, decision) {
    setActionBusy(true);
    setError('');
    try {
      const res = await decideSellerApplication(user, { applicationId, decision });
      setNotice(
        decision === 'approved'
          ? `Application approved and shop "${res.approvedShopId}" created in D1.`
          : 'Application marked as rejected.'
      );
      await loadTab('applications');
    } catch (err) {
      setError(err.message || 'Could not process application.');
    } finally {
      setActionBusy(false);
    }
  }

  const q = search.trim().toLowerCase();

  return (
    <DashboardShell
      roleLabel="Daily Tail Admin"
      pageTitle={NAV_TITLES[activeTab] || 'Overview'}
      isAdmin
      dark={dark}
      onToggleDark={onToggleDark}
      userEmail={portalAccount?.email || user.email}
      userName={portalAccount?.displayName || user.displayName}
      navSections={ADMIN_NAV}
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
              'Live platform snapshot from Daily Tail D1 across users, shops, sales, and logins.'}
            {activeTab === 'users' &&
              'Monthly active users (30-day window) and registered pet parent profiles.'}
            {activeTab === 'sellers' &&
              'Shop inventory, order sales, ratings, and seller portal account controls.'}
            {activeTab === 'sales' &&
              'Goodies orders, revenue totals, and fulfillment status management.'}
            {activeTab === 'drivers' &&
              'Manage the accounts allowed to receive and deliver orders.'}
            {activeTab === 'applications' &&
              'Review pending seller applications and approve new Goodies shops.'}
          </p>
        </div>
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
        const metrics = overview?.metrics || {};
        const categories = overview?.categories || [];
        const maxCategoryCount = Math.max(1, ...categories.map((c) => c.count));
        const categoryColumns = Array.from(
          { length: Math.ceil(categories.length / 5) },
          (_, index) => categories.slice(index * 5, index * 5 + 5),
        );
        const shops = (overview?.shops || []).filter(
          (s) =>
            !q ||
            s.name.toLowerCase().includes(q) ||
            s.location.toLowerCase().includes(q)
        );
        const recentLogins = overview?.recentLogins || [];

        return (
          <>
            <section className="sf-kpi-grid">
              <div className="sf-kpi-card">
                <div className="sf-kpi-top">
                  <span className="sf-kpi-label">Monthly Active Users</span>
                  <span className="sf-kpi-icon blue">
                    <Users size={18} />
                  </span>
                </div>
                <div className="sf-kpi-value">
                  {loading ? '—' : metrics.monthlyActiveUsers ?? 0}
                </div>
                <div className="sf-kpi-sub">
                  {metrics.totalUsers ?? 0} total registered profiles
                </div>
              </div>

              <div className="sf-kpi-card">
                <div className="sf-kpi-top">
                  <span className="sf-kpi-label">Active Shops</span>
                  <span className="sf-kpi-icon sand">
                    <Store size={18} />
                  </span>
                </div>
                <div className="sf-kpi-value">
                  {loading ? '—' : metrics.totalShops ?? 0}
                </div>
                <div className="sf-kpi-sub">
                  {metrics.pendingApplications ?? 0} pending applications
                </div>
              </div>

              <div className="sf-kpi-card">
                <div className="sf-kpi-top">
                  <span className="sf-kpi-label">Total Sales</span>
                  <span className="sf-kpi-icon peach">
                    <ShoppingBag size={18} />
                  </span>
                </div>
                <div className="sf-kpi-value">
                  {loading ? '—' : `₱${Number(metrics.totalSales ?? 0).toFixed(2)}`}
                </div>
                <div className="sf-kpi-sub">
                  {metrics.totalOrders ?? 0} orders recorded
                </div>
              </div>

              <div className="sf-kpi-card">
                <div className="sf-kpi-top">
                  <span className="sf-kpi-label">Listed Products</span>
                  <span className="sf-kpi-icon pink">
                    <Package size={18} />
                  </span>
                </div>
                <div className="sf-kpi-value">
                  {loading ? '—' : metrics.totalProducts ?? 0}
                </div>
                <div className="sf-kpi-sub">
                  {metrics.inStockProducts ?? 0} in stock · {metrics.totalReviews ?? 0} reviews
                </div>
              </div>
            </section>

            <section className="sf-grid-2">
              <div className="sf-panel">
                <div className="sf-panel-head">
                  <h2>Revenue Over Time</h2>
                  <p>Successful deliveries · last 14 days</p>
                </div>
                <RevenueLineChart rows={overview?.revenueTrend || []} />
              </div>

              <div className="sf-panel">
                <div className="sf-panel-head">
                  <h2>Catalog Distribution by Category</h2>
                  <p>Products stored across all Goodies shops · five per column</p>
                </div>
                {categoryColumns.length === 0 ? (
                  <div className="sf-empty">No catalog data yet.</div>
                ) : (
                  <div className="sf-category-columns">
                    {categoryColumns.map((column, columnIndex) => (
                      <div className="sf-category-column" key={columnIndex}>
                        <div className="sf-category-column-heading">
                          <strong>{columnIndex + 1}</strong>
                          <span>Categories {columnIndex * 5 + 1}–{columnIndex * 5 + column.length}</span>
                        </div>
                        <div className="sf-bars">
                          {column.map((cat) => (
                            <div key={cat.name} className="sf-bar-row">
                              <div className="sf-bar-meta">
                                <span title={cat.name}>{cat.name}</span>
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
                      </div>
                    ))}
                  </div>
                )}
              </div>
            </section>

            <section className="sf-panel">
              <div className="sf-panel-head">
                <h2>Goodies Shops Overview</h2>
                <p>Store performance and inventory summary from D1</p>
              </div>
              <div className="sf-table-wrap">
                <table className="sf-table">
                  <thead>
                    <tr>
                      <th>Shop</th>
                      <th>Location</th>
                      <th>Products</th>
                      <th>In Stock</th>
                      <th>Reviews</th>
                      <th>Rating</th>
                    </tr>
                  </thead>
                  <tbody>
                    {shops.map((shop) => (
                      <tr key={shop.id}>
                        <td>
                          <div className="sf-table-primary">{shop.name}</div>
                          <span className="sf-table-badge">{shop.badge || 'SHOP'}</span>
                        </td>
                        <td>{shop.location}</td>
                        <td>{shop.productCount}</td>
                        <td>{shop.inStockCount}</td>
                        <td>{shop.reviewCount}</td>
                        <td>
                          <span className="sf-rating">
                            <Star size={13} />
                            {shop.avgRating > 0 ? shop.avgRating.toFixed(1) : '—'}
                          </span>
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </section>

            <section className="sf-panel">
              <div className="sf-panel-head">
                <h2>Recent Portal Logins</h2>
                <p>Recorded in D1 `portal_login_logs`</p>
              </div>
              {recentLogins.length === 0 ? (
                <div className="sf-empty">No portal logins recorded yet.</div>
              ) : (
                <div className="sf-activity-list">
                  {recentLogins.map((log) => (
                    <div key={log.id} className="sf-activity-item">
                      <span className={`sf-dot ${log.portal === 'admin' ? 'peach' : 'blue'}`} />
                      <div className="sf-activity-body">
                        <strong>{log.email}</strong>
                        <span>
                          {log.portal.toUpperCase()} ·{' '}
                          {new Date(log.loggedInAt).toLocaleString()}
                        </span>
                      </div>
                    </div>
                  ))}
                </div>
              )}
            </section>
          </>
        );
      })()}

      {/* 2. USERS & MAU TAB */}
      {activeTab === 'users' && (() => {
        const summary = usersData?.summary || {};
        const users = (usersData?.users || []).filter(
          (u) =>
            !q ||
            u.displayName.toLowerCase().includes(q) ||
            u.email.toLowerCase().includes(q)
        );
        return (
          <>
            <section className="sf-kpi-grid" style={{ gridTemplateColumns: 'repeat(3, minmax(0, 1fr))' }}>
              <div className="sf-kpi-card">
                <div className="sf-kpi-top">
                  <span className="sf-kpi-label">Monthly Active Users (30d)</span>
                  <span className="sf-kpi-icon blue"><Activity size={18} /></span>
                </div>
                <div className="sf-kpi-value">{loading ? '—' : summary.monthlyActiveUsers ?? 0}</div>
                <div className="sf-kpi-sub">Active in the last 30 days</div>
              </div>
              <div className="sf-kpi-card">
                <div className="sf-kpi-top">
                  <span className="sf-kpi-label">Total Registered Users</span>
                  <span className="sf-kpi-icon sand"><Users size={18} /></span>
                </div>
                <div className="sf-kpi-value">{loading ? '—' : summary.totalUsers ?? 0}</div>
                <div className="sf-kpi-sub">Synced from Firebase Auth &amp; D1</div>
              </div>
              <div className="sf-kpi-card">
                <div className="sf-kpi-top">
                  <span className="sf-kpi-label">Users With Pets</span>
                  <span className="sf-kpi-icon pink"><Star size={18} /></span>
                </div>
                <div className="sf-kpi-value">{loading ? '—' : summary.withPets ?? 0}</div>
                <div className="sf-kpi-sub">Have at least 1 pet profile</div>
              </div>
            </section>

            <section className="sf-panel">
              <div className="sf-panel-head">
                <h2>Registered Users</h2>
                <p>Sorted by most recently active</p>
              </div>
              <div className="sf-table-wrap">
                <table className="sf-table">
                  <thead>
                    <tr>
                      <th>User</th>
                      <th>Email</th>
                      <th>Pets</th>
                      <th>Role</th>
                      <th>30-Day Status</th>
                      <th>Last Active</th>
                    </tr>
                  </thead>
                  <tbody>
                    {users.map((u) => (
                      <tr key={u.uid}>
                        <td className="sf-table-primary">{u.displayName}</td>
                        <td>{u.email || '—'}</td>
                        <td>{u.petCount}</td>
                        <td><span className="sf-table-badge">{u.portalRole.toUpperCase()}</span></td>
                        <td>
                          <span className={`sf-stock-pill ${u.isMau ? 'in' : 'out'}`}>
                            {u.isMau ? 'Active (30d)' : 'Inactive'}
                          </span>
                        </td>
                        <td>{new Date(u.updatedAt).toLocaleString()}</td>
                      </tr>
                    ))}
                    {users.length === 0 && !loading && (
                      <tr><td colSpan={6} className="sf-empty">No users found.</td></tr>
                    )}
                  </tbody>
                </table>
              </div>
            </section>
          </>
        );
      })()}

      {/* 3. SELLERS PERFORMANCE TAB */}
      {activeTab === 'sellers' && (() => {
        const shops = (sellersData?.shops || []).filter(
          (s) =>
            !q ||
            s.name.toLowerCase().includes(q) ||
            s.location.toLowerCase().includes(q)
        );
        const accounts = (sellersData?.sellerAccounts || []).filter(
          (a) =>
            !q ||
            a.email.toLowerCase().includes(q) ||
            a.displayName.toLowerCase().includes(q)
        );
        return (
          <>
            <section className="sf-panel" style={{ marginBottom: 18 }}>
              <div className="sf-panel-head">
                <h2>Shop Performance</h2>
                <p>Orders, sales revenue, inventory, and ratings per Goodies shop</p>
              </div>
              <div className="sf-table-wrap">
                <table className="sf-table">
                  <thead>
                    <tr>
                      <th>Shop</th>
                      <th>Products</th>
                      <th>In Stock</th>
                      <th>Orders</th>
                      <th>Total Sales</th>
                      <th>Rating</th>
                    </tr>
                  </thead>
                  <tbody>
                    {shops.map((s) => (
                      <tr key={s.id}>
                        <td>
                          <div className="sf-table-primary">{s.name}</div>
                          <span style={{ fontSize: 11.5, color: 'var(--dt-muted)' }}>
                            {s.location}
                          </span>
                        </td>
                        <td>{s.productCount}</td>
                        <td>{s.inStockCount}</td>
                        <td>{s.orderCount}</td>
                        <td><strong>₱{Number(s.totalSales).toFixed(2)}</strong></td>
                        <td>
                          <span className="sf-rating">
                            <Star size={13} />
                            {s.avgRating > 0 ? `${s.avgRating.toFixed(1)} (${s.reviewCount})` : '—'}
                          </span>
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </section>

            <section className="sf-panel">
              <div className="sf-panel-head">
                <h2>Seller Portal Accounts</h2>
                <p>Manage seller portal access and account status</p>
              </div>
              <div className="sf-table-wrap">
                <table className="sf-table">
                  <thead>
                    <tr>
                      <th>Seller</th>
                      <th>Email</th>
                      <th>Linked Shop</th>
                      <th>Status</th>
                      <th>Action</th>
                    </tr>
                  </thead>
                  <tbody>
                    {accounts.map((acc) => (
                      <tr key={acc.uid}>
                        <td className="sf-table-primary">{acc.displayName || 'Seller'}</td>
                        <td>{acc.email}</td>
                        <td>{acc.shopId || 'Unassigned'}</td>
                        <td>
                          <span className={`sf-stock-pill ${acc.status === 'active' ? 'in' : 'out'}`}>
                            {acc.status}
                          </span>
                        </td>
                        <td>
                          <button
                            type="button"
                            className="sf-action-btn"
                            disabled={actionBusy}
                            onClick={() => handleToggleSellerStatus(acc)}
                          >
                            {acc.status === 'suspended' ? 'Activate' : 'Suspend'}
                          </button>
                        </td>
                      </tr>
                    ))}
                    {accounts.length === 0 && !loading && (
                      <tr><td colSpan={5} className="sf-empty">No seller portal accounts yet.</td></tr>
                    )}
                  </tbody>
                </table>
              </div>
            </section>
          </>
        );
      })()}

      {/* 4. SALES & ORDERS TAB */}
      {activeTab === 'sales' && (() => {
        const summary = salesData?.summary || {};
        const orders = (salesData?.orders || []).filter(
          (o) =>
            !q ||
            o.id.toLowerCase().includes(q) ||
            o.sellerName.toLowerCase().includes(q) ||
            o.buyerEmail.toLowerCase().includes(q)
        );
        return (
          <>
            <section className="sf-kpi-grid">
              <div className="sf-kpi-card">
                <div className="sf-kpi-top">
                  <span className="sf-kpi-label">Total Revenue</span>
                  <span className="sf-kpi-icon blue"><ShoppingBag size={18} /></span>
                </div>
                <div className="sf-kpi-value">
                  {loading ? '—' : `₱${Number(summary.totalRevenue ?? 0).toFixed(2)}`}
                </div>
                <div className="sf-kpi-sub">Across all Goodies orders</div>
              </div>
              <div className="sf-kpi-card">
                <div className="sf-kpi-top">
                  <span className="sf-kpi-label">Total Orders</span>
                  <span className="sf-kpi-icon sand"><Package size={18} /></span>
                </div>
                <div className="sf-kpi-value">{loading ? '—' : summary.totalOrders ?? 0}</div>
                <div className="sf-kpi-sub">
                  Avg ₱{Number(summary.avgOrderValue ?? 0).toFixed(2)} per order
                </div>
              </div>
              <div className="sf-kpi-card">
                <div className="sf-kpi-top">
                  <span className="sf-kpi-label">In Progress</span>
                  <span className="sf-kpi-icon peach"><Activity size={18} /></span>
                </div>
                <div className="sf-kpi-value">
                  {loading ? '—' : (summary.processingCount ?? 0) + (summary.deliveringCount ?? 0)}
                </div>
                <div className="sf-kpi-sub">
                  {summary.processingCount ?? 0} processing · {summary.deliveringCount ?? 0} delivering
                </div>
              </div>
              <div className="sf-kpi-card">
                <div className="sf-kpi-top">
                  <span className="sf-kpi-label">Delivered</span>
                  <span className="sf-kpi-icon pink"><CheckCircle2 size={18} /></span>
                </div>
                <div className="sf-kpi-value">{loading ? '—' : summary.deliveredCount ?? 0}</div>
                <div className="sf-kpi-sub">Completed orders</div>
              </div>
            </section>

            <section className="sf-panel">
              <div className="sf-panel-head">
                <h2>Orders &amp; Fulfillment</h2>
                <p>Update order delivery status in D1</p>
              </div>
              <div className="sf-table-wrap">
                <table className="sf-table">
                  <thead>
                    <tr>
                      <th>Order</th>
                      <th>Buyer</th>
                      <th>Shop</th>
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
                        <td>{o.sellerName}</td>
                        <td><strong>₱{Number(o.totalAmount).toFixed(2)}</strong></td>
                        <td>{o.paymentMethod || '—'}</td>
                        <td>
                          <div className="sf-btn-group">
                            <span className={`sf-stock-pill ${o.status === 'successful_delivery' ? 'in' : ['cancelled','unsuccessful_delivery'].includes(o.status) ? 'out' : 'low'}`}>{o.status === 'packed' ? 'Waiting for shipment' : String(o.status).replaceAll('_', ' ').replace(/^./, (c) => c.toUpperCase())}</span>
                            {o.status === 'shipped' && <button type="button" className="sf-action-btn approve" disabled={actionBusy} onClick={() => { setDriverPage(0); setAssigningOrder(o); }}>Assign rider</button>}
                          </div>
                        </td>
                      </tr>
                    ))}
                    {orders.length === 0 && !loading && (
                      <tr><td colSpan={6} className="sf-empty">No orders placed yet.</td></tr>
                    )}
                  </tbody>
                </table>
              </div>
            </section>
          </>
        );
      })()}

      {activeTab === 'drivers' && (() => {
        const drivers = driversData?.drivers || [];
        return (
          <div className="sf-driver-admin-layout">
            <section className="sf-panel">
              <div className="sf-panel-head">
                <h2>Delivery driver roster</h2>
                <p>Only active accounts registered here can be assigned orders or use the delivery app.</p>
              </div>
              <div className="sf-table-wrap">
                <table className="sf-table">
                  <thead><tr><th>Driver</th><th>Email</th><th>Firebase UID</th><th>Status</th></tr></thead>
                  <tbody>{drivers.map((driver) => (
                    <tr key={driver.uid}>
                      <td><span className="sf-driver-person">{driver.photoUrl ? <img src={driver.photoUrl} alt="" /> : <span className="sf-driver-avatar-fallback">{driver.displayName.slice(0, 1).toUpperCase()}</span>}<strong>{driver.displayName}</strong></span></td>
                      <td>{driver.email}</td><td><code>{driver.uid}</code></td><td><span className="sf-stock-pill in">Active</span></td>
                    </tr>
                  ))}{drivers.length === 0 && !loading && <tr><td colSpan={4} className="sf-empty">No drivers registered yet. Add a Firebase account below.</td></tr>}</tbody>
                </table>
              </div>
            </section>
            <section className="sf-panel">
              <div className="sf-panel-head"><h2>Register a driver account</h2><p>Create the account in Firebase Authentication first, then add its UID here. Passwords belong in Firebase Auth and are never stored in the driver database.</p></div>
              <form className="sf-driver-register" onSubmit={handleRegisterDriver}>
                <label className="sf-field"><span>Firebase user UID</span><input required value={newDriver.uid} onChange={(e) => setNewDriver({ ...newDriver, uid: e.target.value })} placeholder="Copy from Firebase Authentication" /></label>
                <div className="sf-form-row">
                  <label className="sf-field"><span>Driver name</span><input required value={newDriver.displayName} onChange={(e) => setNewDriver({ ...newDriver, displayName: e.target.value })} /></label>
                  <label className="sf-field"><span>Email</span><input required type="email" value={newDriver.email} onChange={(e) => setNewDriver({ ...newDriver, email: e.target.value })} /></label>
                </div>
                <label className="sf-field"><span>Photo URL (optional)</span><input type="url" value={newDriver.photoUrl} onChange={(e) => setNewDriver({ ...newDriver, photoUrl: e.target.value, photoData: '' })} placeholder="https://…" /></label>
                <label className="sf-field"><span>Or upload from this device</span><input type="file" accept=".jpg,.jpeg,.png,.webp,image/jpeg,image/png,image/webp" onChange={handleDriverPhotoFile} /><small className="sf-muted">JPG, PNG, or WebP · maximum 500 KB</small></label>
                {(newDriver.photoData || newDriver.photoUrl) && <div className="sf-driver-photo-preview"><img src={newDriver.photoData || newDriver.photoUrl} alt="Driver photo preview" /><span>Photo preview</span><button type="button" className="sf-action-btn" onClick={() => setNewDriver({ ...newDriver, photoUrl: '', photoData: '' })}>Remove photo</button></div>}
                <button className="sf-action-btn approve" disabled={actionBusy} type="submit">Register driver</button>
              </form>
            </section>
          </div>
        );
      })()}

      {/* 5. SELLER APPLICATIONS TAB */}
      {activeTab === 'applications' && (() => {
        const applications = (appsData?.applications || []).filter(
          (a) =>
            !q ||
            a.shopName.toLowerCase().includes(q) ||
            a.ownerName.toLowerCase().includes(q) ||
            a.email.toLowerCase().includes(q)
        );
        return (
          <section className="sf-panel">
            <div className="sf-panel-head">
              <h2>Seller Applications</h2>
              <p>Approving an application creates the shop in `goodies_shops` and activates seller access</p>
            </div>
            <div className="sf-table-wrap">
              <table className="sf-table">
                <thead>
                  <tr>
                    <th>Shop &amp; Owner</th>
                    <th>Contact</th>
                    <th>Category</th>
                    <th>Payout</th>
                    <th>Status</th>
                    <th>Decision</th>
                  </tr>
                </thead>
                <tbody>
                  {applications.map((app) => (
                    <tr key={app.id}>
                      <td>
                        <div className="sf-table-primary">{app.shopName}</div>
                        <span style={{ fontSize: 11.5, color: 'var(--dt-muted)' }}>
                          {app.ownerName} · {app.businessType}
                        </span>
                      </td>
                      <td>
                        <div>{app.email || '—'}</div>
                        <span style={{ fontSize: 11, color: 'var(--dt-muted)' }}>{app.phone}</span>
                      </td>
                      <td>{app.category}</td>
                      <td>{app.payoutMethod}</td>
                      <td>
                        <span
                          className={`sf-stock-pill ${
                            app.status === 'approved'
                              ? 'in'
                              : app.status === 'rejected'
                                ? 'out'
                                : 'pending'
                          }`}
                        >
                          {app.status}
                        </span>
                      </td>
                      <td>
                        {app.status === 'pending' ? (
                          <div className="sf-btn-group">
                            <button
                              type="button"
                              className="sf-action-btn approve"
                              disabled={actionBusy}
                              onClick={() => handleApplicationDecision(app.id, 'approved')}
                            >
                              <CheckCircle2 size={14} />
                              Approve
                            </button>
                            <button
                              type="button"
                              className="sf-action-btn reject"
                              disabled={actionBusy}
                              onClick={() => handleApplicationDecision(app.id, 'rejected')}
                            >
                              <XCircle size={14} />
                              Reject
                            </button>
                          </div>
                        ) : (
                          <span style={{ fontSize: 11.5, color: 'var(--dt-muted)' }}>
                            {app.approvedShopId ? `Shop: ${app.approvedShopId}` : 'Reviewed'}
                          </span>
                        )}
                      </td>
                    </tr>
                  ))}
                  {applications.length === 0 && !loading && (
                    <tr><td colSpan={6} className="sf-empty">No seller applications yet.</td></tr>
                  )}
                </tbody>
              </table>
            </div>
          </section>
        );
      })()}
      {assigningOrder && (
        <div className="dt-modal-backdrop" role="presentation">
          <section className="dt-modal dt-driver-modal" role="dialog" aria-modal="true" aria-labelledby="assign-rider-title">
            <h2 id="assign-rider-title">Assign delivery rider</h2>
            <p>Order #{assigningOrder.id} will become Ready for delivery. Choose an active driver account.</p>
            <div className="sf-driver-grid">
              {(driversData?.drivers || []).slice(driverPage * 5, driverPage * 5 + 5).map((rider) => {
                const selected = rider.uid === driverUid;
                return <button key={rider.uid} type="button" className={`sf-driver-choice${selected ? ' selected' : ''}`} onClick={() => { setDriverUid(rider.uid); setDriverName(rider.displayName); setDriverPhoto(rider.photoUrl || ''); }}>
                  {rider.photoUrl ? <img src={rider.photoUrl} alt="" /> : <span className="sf-driver-avatar-fallback">{rider.displayName.slice(0, 1).toUpperCase()}</span>}
                  <strong>{rider.displayName}</strong><small>{rider.email}</small>
                </button>;
              })}
            </div>
            {(driversData?.drivers || []).length === 0 && <p className="sf-empty">No active drivers yet. Add them under Admin → Delivery Drivers.</p>}
            {(driversData?.drivers || []).length > 5 && <div className="sf-driver-pages"><button type="button" className="sf-action-btn" disabled={driverPage === 0} onClick={() => setDriverPage((page) => page - 1)}>Previous</button><span>Page {driverPage + 1} of {Math.ceil((driversData?.drivers || []).length / 5)}</span><button type="button" className="sf-action-btn" disabled={(driverPage + 1) * 5 >= (driversData?.drivers || []).length} onClick={() => setDriverPage((page) => page + 1)}>Next 5</button></div>}
            {driverUid && <p className="sf-muted">Selected: {driverPhoto && <img className="sf-driver-selected-photo" src={driverPhoto} alt="" />} {driverName}</p>}
            <div className="sf-btn-group" style={{ justifyContent: 'flex-end', marginTop: 18 }}>
              <button className="sf-action-btn" onClick={() => setAssigningOrder(null)}>Cancel</button>
              <button className="sf-action-btn approve" disabled={actionBusy || !driverUid.trim()} onClick={handleAssignDriver}>Assign</button>
            </div>
          </section>
        </div>
      )}
    </DashboardShell>
  );
}
