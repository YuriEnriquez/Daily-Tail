import PortalAuthCard from '../components/PortalAuthCard';

export default function AdminLoginPage({ dark, onSignedIn, onNavigate }) {
  return (
    <PortalAuthCard
      role="admin"
      dark={dark}
      onSignedIn={onSignedIn}
      onNavigate={onNavigate}
    />
  );
}
