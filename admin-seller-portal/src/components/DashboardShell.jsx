import { useState } from 'react';
import {
  Bell,
  ChevronRight,
  LogOut,
  Menu,
  Moon,
  Search,
  Sun,
  X,
} from 'lucide-react';

export default function DashboardShell({
  roleLabel,
  pageTitle = 'Overview',
  isAdmin,
  dark,
  onToggleDark,
  userEmail,
  userName,
  navSections,
  activeNavId,
  onSelectNav,
  onSignOut,
  busy,
  searchQuery,
  onSearchChange,
  children,
}) {
  const [sidebarOpen, setSidebarOpen] = useState(false);

  const logoSrc = dark
    ? '/daily_tail_darkmode-wobg.png'
    : '/Daily_Tail-removebg-preview.png';

  const initials = (userName || userEmail || 'DT')
    .trim()
    .slice(0, 2)
    .toUpperCase();

  return (
    <div className="sf-shell">
      {sidebarOpen && (
        <div
          className="sf-backdrop"
          onClick={() => setSidebarOpen(false)}
          aria-hidden="true"
        />
      )}

      {/* SvelteForge-inspired Left Sidebar */}
      <aside className={`sf-sidebar ${sidebarOpen ? 'open' : ''}`}>
        <div className="sf-brand">
          <div className="sf-brand-left">
            <img src={logoSrc} alt="Daily Tail" className="sf-brand-logo" />
            <div>
              <div className="sf-brand-name">Daily Tail</div>
              <span className={`sf-role-tag ${isAdmin ? 'admin' : 'seller'}`}>
                {roleLabel}
              </span>
            </div>
          </div>
          <button
            type="button"
            className="sf-mobile-close"
            onClick={() => setSidebarOpen(false)}
            aria-label="Close sidebar"
          >
            <X size={18} />
          </button>
        </div>

        <nav className="sf-nav" aria-label="Dashboard navigation">
          {navSections.map((section) => (
            <div key={section.title} className="sf-nav-group">
              <div className="sf-nav-label">{section.title}</div>
              {section.items.map((item) => {
                const Icon = item.icon;
                const active = activeNavId === item.id;
                return (
                  <button
                    key={item.id}
                    type="button"
                    className={`sf-nav-item ${active ? 'active' : ''} ${item.disabled ? 'soon' : ''}`}
                    onClick={() => {
                      onSelectNav(item);
                      setSidebarOpen(false);
                    }}
                  >
                    <Icon size={17} />
                    <span className="sf-nav-text">{item.label}</span>
                    {item.disabled ? (
                      <span className="sf-soon-pill">Soon</span>
                    ) : (
                      active && <ChevronRight size={14} />
                    )}
                  </button>
                );
              })}
            </div>
          ))}
        </nav>

        <div className="sf-sidebar-footer">
          <div className="sf-user-mini">
            <div className={`sf-avatar ${isAdmin ? 'admin' : 'seller'}`}>
              {initials}
            </div>
            <div className="sf-user-meta">
              <strong>{userName || 'Portal User'}</strong>
              <span>{userEmail}</span>
            </div>
          </div>
          <button
            type="button"
            className="sf-signout-btn"
            disabled={busy}
            onClick={onSignOut}
          >
            <LogOut size={15} />
            Sign Out
          </button>
        </div>
      </aside>

      {/* Main Content Area */}
      <div className="sf-main">
        <header className="sf-topbar">
          <div className="sf-topbar-left">
            <button
              type="button"
              className="sf-menu-btn"
              onClick={() => setSidebarOpen(true)}
              aria-label="Open menu"
            >
              <Menu size={19} />
            </button>
            <div className="sf-breadcrumb">
              <span>{roleLabel}</span>
              <ChevronRight size={14} />
              <strong>{pageTitle}</strong>
            </div>
          </div>

          <div className="sf-topbar-right">
            <div className="sf-search">
              <Search size={15} />
              <input
                type="text"
                placeholder="Search overview..."
                value={searchQuery}
                onChange={(e) => onSearchChange(e.target.value)}
              />
            </div>

            <button
              type="button"
              className="sf-icon-btn"
              onClick={onToggleDark}
              title={dark ? 'Switch to light mode' : 'Switch to dark mode'}
            >
              {dark ? <Sun size={17} /> : <Moon size={17} />}
            </button>

            <button
              type="button"
              className="sf-icon-btn"
              title="Notifications"
            >
              <Bell size={17} />
            </button>
          </div>
        </header>

        <div className="sf-content">{children}</div>
      </div>
    </div>
  );
}
