import { HeroKeycap } from "@/components/HeroKeycap";
import { InstallSection } from "@/components/InstallSection";
import { PermissionsSection } from "@/components/PermissionsSection";
import { PrivacySection } from "@/components/PrivacySection";
import { ShortcutsSection } from "@/components/ShortcutsSection";
import { SiteFooter } from "@/components/SiteFooter";
import { SiteHeader } from "@/components/SiteHeader";
import { UpdatesSection } from "@/components/UpdatesSection";
import { page } from "./styles";

export function HomePage() {
  return (
    <div className={page}>
      <SiteHeader />
      <main>
        <HeroKeycap />
        <PrivacySection />
        <ShortcutsSection />
        <UpdatesSection />
        <InstallSection />
        <PermissionsSection />
      </main>
      <SiteFooter />
    </div>
  );
}
