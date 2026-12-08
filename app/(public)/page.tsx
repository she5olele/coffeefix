import { HomeView } from "@/components/home/HomeView";
import { getI18n } from "@/lib/i18n";
import { getCurrentUser } from "@/lib/auth";
import { getCategoryTree, getDirectory, getTestimonials } from "@/lib/data/public";

export default async function HomePage() {
  const [{ t, locale }, user, categories, technicians, testimonials] = await Promise.all([
    getI18n(), getCurrentUser(), getCategoryTree(), getDirectory(), getTestimonials(),
  ]);
  return (
    <HomeView
      t={t}
      locale={locale}
      categories={categories}
      technicians={technicians}
      testimonials={testimonials}
      signedIn={Boolean(user)}
    />
  );
}
