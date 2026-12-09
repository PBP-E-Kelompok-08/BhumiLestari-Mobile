"""Real DRF TokenAuthentication checks; loaded only by the isolated QA runner."""

from django.core.cache import cache
from django.test import TestCase
from django.urls import reverse
from rest_framework.authtoken.models import Token
from rest_framework.test import APIClient

from apps.checkout.models import Order, OrderItem
from apps.reviews.models import BalasanUlasan, LaporanUlasan, UlasanToko
from apps.reviews.tests import buat_admin, buat_buyer, buat_produk, buat_seller, buat_ulasan


class TokenReviewRolesTest(TestCase):
    def setUp(self):
        cache.clear()
        self.seller, self.store = buat_seller('qa-seller', 'Toko QA')
        self.other_seller, self.other_store = buat_seller('qa-other-seller', 'Toko Lain')
        self.buyer = buat_buyer('qa-buyer')
        self.other_buyer = buat_buyer('qa-other-buyer')
        self.admin = buat_admin()
        self.product = buat_produk(self.store)
        self.review = buat_ulasan(self.store, self.buyer, self.product, 4, komentar='Bagus')
        self.list_url = reverse('reviews_api:daftar-toko', args=[self.store.id])
        self.detail_url = reverse('reviews_api:detail', args=[self.review.id])
        self.reply_url = reverse('reviews_api:balasan', args=[self.review.id])
        self.report_url = reverse('reviews_api:laporan', args=[self.review.id])
        self.moderation_url = reverse('reviews_api:daftar-laporan')

    def client_for(self, user=None):
        client = APIClient()
        if user is not None:
            client.credentials(HTTP_AUTHORIZATION=f'Token {Token.objects.get_or_create(user=user)[0].key}')
        return client

    def payload(self):
        return {'produk_id': str(self.product.id), 'rating': 5, 'komentar': 'Nyaman'}

    def test_guest_reads_public_but_cannot_mutate_or_moderate(self):
        client = self.client_for()
        result = client.get(self.list_url)
        self.assertEqual(result.status_code, 200)
        self.assertNotEqual(result.json()['ulasan'][0]['pembeli'], self.buyer.full_name)
        for method, url, data in [
            ('post', self.list_url, self.payload()),
            ('patch', self.detail_url, {'rating': 5}),
            ('delete', self.detail_url, {}),
            ('post', self.reply_url, {'pesan': 'Terima kasih'}),
            ('post', self.report_url, {'alasan': 'Konten tidak pantas'}),
            ('get', self.moderation_url, {}),
        ]:
            with self.subTest(method=method, url=url):
                self.assertEqual(getattr(client, method)(url, data, format='json').status_code, 403)
        self.assertTrue(UlasanToko.objects.filter(pk=self.review.id).exists())

    def test_all_authenticated_roles_read_public_reviews(self):
        for user in [self.buyer, self.seller, self.admin]:
            with self.subTest(role=user.role):
                result = self.client_for(user).get(self.list_url)
                self.assertEqual(result.status_code, 200)
                self.assertEqual(result.json()['ulasan'][0]['pembeli'], self.buyer.full_name)

    def test_completed_buyer_creates_updates_and_deletes_own_review(self):
        self.review.delete()
        order = Order.objects.create(
            buyer=self.buyer, seller=self.store, store_name=self.store.store_name,
            recipient_name='QA Buyer', phone='08123456789', shipping_address='Alamat QA',
            status='selesai',
        )
        OrderItem.objects.create(order=order, product=self.product,
                                 product_name=self.product.name, price=10000, quantity=1)
        client = self.client_for(self.buyer)
        self.assertEqual(client.post(self.list_url, self.payload(), format='json').status_code, 201)
        created = UlasanToko.objects.get(pembeli=self.buyer)
        url = reverse('reviews_api:detail', args=[created.id])
        self.assertEqual(client.patch(url, {'rating': 3}, format='json').status_code, 200)
        created.refresh_from_db()
        self.assertEqual(created.rating, 3)
        self.assertEqual(client.delete(url).status_code, 204)
        self.assertFalse(UlasanToko.objects.filter(pk=created.id).exists())

    def test_buyer_without_completed_purchase_cannot_create(self):
        self.review.delete()
        result = self.client_for(self.buyer).post(self.list_url, self.payload(), format='json')
        self.assertEqual(result.status_code, 403)
        self.assertFalse(UlasanToko.objects.exists())

    def test_seller_and_admin_cannot_create_customer_review(self):
        for user in [self.seller, self.admin]:
            with self.subTest(role=user.role):
                result = self.client_for(user).post(self.list_url, self.payload(), format='json')
                self.assertEqual(result.status_code, 403)
        self.assertEqual(UlasanToko.objects.count(), 1)

    def test_foreign_buyer_and_seller_cannot_change_review(self):
        for user in [self.other_buyer, self.seller, self.other_seller]:
            client = self.client_for(user)
            with self.subTest(role=user.role):
                self.assertEqual(client.patch(self.detail_url, {'rating': 1}, format='json').status_code, 403)
                self.assertEqual(client.delete(self.detail_url).status_code, 403)
        self.review.refresh_from_db()
        self.assertEqual(self.review.rating, 4)

    def test_non_owner_cannot_reply_or_report(self):
        for user in [self.buyer, self.other_seller, self.admin]:
            client = self.client_for(user)
            with self.subTest(role=user.role):
                self.assertEqual(client.post(self.reply_url, {'pesan': 'Balasan'}, format='json').status_code, 403)
                self.assertEqual(client.post(self.report_url, {'alasan': 'Konten tidak pantas'}, format='json').status_code, 403)
        self.assertFalse(BalasanUlasan.objects.exists())
        self.assertFalse(LaporanUlasan.objects.exists())

    def test_owner_seller_reply_lifecycle_keeps_buyer_review(self):
        client = self.client_for(self.seller)
        self.assertEqual(client.post(self.reply_url, {'pesan': 'Terima kasih'}, format='json').status_code, 201)
        self.assertEqual(client.patch(self.reply_url, {'pesan': 'Terima kasih banyak'}, format='json').status_code, 200)
        self.assertEqual(BalasanUlasan.objects.get().pesan, 'Terima kasih banyak')
        self.assertEqual(client.delete(self.reply_url).status_code, 204)
        self.assertTrue(UlasanToko.objects.filter(pk=self.review.id).exists())

    def test_buyer_and_seller_cannot_moderate_even_with_report_id(self):
        report = LaporanUlasan.objects.create(ulasan=self.review, pelapor=self.seller, alasan='Alasan QA')
        url = reverse('reviews_api:detail-laporan', args=[report.id])
        for user in [self.buyer, self.seller]:
            client = self.client_for(user)
            with self.subTest(role=user.role):
                self.assertEqual(client.get(self.moderation_url).status_code, 403)
                self.assertEqual(client.patch(url, {'aksi': 'hapus'}, format='json').status_code, 403)
        self.assertTrue(UlasanToko.objects.filter(pk=self.review.id).exists())

    def test_admin_accepts_rejects_and_deletes_seller_reports(self):
        for action in ['terima', 'tolak', 'hapus']:
            with self.subTest(action=action):
                review = buat_ulasan(self.store, self.other_buyer,
                                    buat_produk(self.store, nama=f'Produk {action}'), 2)
                report_url = reverse('reviews_api:laporan', args=[review.id])
                result = self.client_for(self.seller).post(report_url, {'alasan': 'Konten tidak pantas'}, format='json')
                self.assertEqual(result.status_code, 201)
                report = LaporanUlasan.objects.get(ulasan=review)
                client = self.client_for(self.admin)
                self.assertEqual(client.get(self.moderation_url).status_code, 200)
                result = client.patch(reverse('reviews_api:detail-laporan', args=[report.id]), {'aksi': action}, format='json')
                self.assertEqual(result.status_code, 204 if action == 'hapus' else 200)
                if action == 'hapus':
                    self.assertFalse(UlasanToko.objects.filter(pk=review.id).exists())
                    self.assertFalse(LaporanUlasan.objects.filter(pk=report.id).exists())
                else:
                    review.refresh_from_db()
                    report.refresh_from_db()
                    self.assertEqual(review.disembunyikan, action == 'terima')
                    self.assertEqual(report.status, 'diterima' if action == 'terima' else 'ditolak')
                    public = self.client_for().get(self.list_url).json()['ulasan']
                    self.assertEqual(any(item['id'] == review.id for item in public), action == 'tolak')

    def test_invalid_token_cannot_mutate(self):
        client = APIClient()
        client.credentials(HTTP_AUTHORIZATION='Token invalid-qa-token')
        self.assertIn(client.delete(self.detail_url).status_code, [401, 403])
        self.assertTrue(UlasanToko.objects.filter(pk=self.review.id).exists())
