import PortalAuthCard from '../components/PortalAuthCard';

export default function SellerLoginPage({ dark, onSignedIn, onNavigate }) {
  return (
    <PortalAuthCard
      role="seller"
      dark={dark}
      onSignedIn={onSignedIn}
      onNavigate={onNavigate}
    />
  );
}
