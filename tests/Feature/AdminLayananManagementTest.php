<?php

namespace Tests\Feature;

use App\Models\Layanan;
use App\Models\Ticket;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminLayananManagementTest extends TestCase
{
    use RefreshDatabase;

    protected User $adminUser;
    protected User $staffUser;

    protected function setUp(): void
    {
        parent::setUp();

        $this->adminUser = User::factory()->create([
            'name' => 'Super Administrator',
            'role' => 'admin',
            'email' => 'admin@pintas.com',
        ]);

        $this->staffUser = User::factory()->create([
            'name' => 'Staf Teknis',
            'role' => 'staf_bidang',
            'email' => 'staf@pintas.com',
        ]);
    }

    public function test_admin_can_view_layanan_management_page(): void
    {
        $layanan = Layanan::create([
            'nama_layanan' => 'Pengajuan Sertifikat Elektronik',
            'status_aktif' => true,
        ]);

        $response = $this->actingAs($this->adminUser)->get(route('admin.layanan.index'));

        $response->assertStatus(200);
        $response->assertSee('Manajemen Layanan');
        $response->assertSee('Pengajuan Sertifikat Elektronik');
        $response->assertSee('Total Layanan');
        $response->assertSee('Layanan Aktif');
        $response->assertSee('addLayananModal');
        $response->assertSee('editLayananModal');
    }

    public function test_admin_can_search_layanan_by_keyword(): void
    {
        Layanan::create(['nama_layanan' => 'Perbaikan Jaringan Internet', 'status_aktif' => true]);
        Layanan::create(['nama_layanan' => 'Pembuatan Akun Kalbarprov', 'status_aktif' => true]);

        $response = $this->actingAs($this->adminUser)->get(route('admin.layanan.index', ['search' => 'Jaringan']));

        $response->assertStatus(200);
        $response->assertSee('Perbaikan Jaringan Internet');
        $response->assertDontSee('Pembuatan Akun Kalbarprov');
    }

    public function test_admin_can_filter_layanan_by_status(): void
    {
        Layanan::create(['nama_layanan' => 'Layanan Aktif A', 'status_aktif' => true]);
        Layanan::create(['nama_layanan' => 'Layanan Nonaktif B', 'status_aktif' => false]);

        $response = $this->actingAs($this->adminUser)->get(route('admin.layanan.index', ['status' => 'nonaktif']));

        $response->assertStatus(200);
        $response->assertSee('Layanan Nonaktif B');
        $response->assertDontSee('Layanan Aktif A');
    }

    public function test_admin_can_store_new_layanan(): void
    {
        $response = $this->actingAs($this->adminUser)->post(route('admin.layanan.store'), [
            'nama_layanan' => 'Pengembangan Aplikasi Baru',
        ]);

        $response->assertRedirect(route('admin.layanan.index'));
        $response->assertSessionHas('success', 'Data layanan berhasil ditambahkan!');

        $this->assertDatabaseHas('layanan', [
            'nama_layanan' => 'Pengembangan Aplikasi Baru',
            'status_aktif' => 1,
        ]);
    }

    public function test_validation_prevents_duplicate_nama_layanan(): void
    {
        Layanan::create(['nama_layanan' => 'Kendala E-Kinerja', 'status_aktif' => true]);

        $response = $this->actingAs($this->adminUser)->post(route('admin.layanan.store'), [
            'nama_layanan' => 'Kendala E-Kinerja',
        ]);

        $response->assertSessionHasErrors(['nama_layanan']);
    }

    public function test_admin_can_update_layanan(): void
    {
        $layanan = Layanan::create(['nama_layanan' => 'Nama Lama', 'status_aktif' => true]);

        $response = $this->actingAs($this->adminUser)->put(route('admin.layanan.update', $layanan), [
            'nama_layanan' => 'Nama Baru Yang Direvisi',
        ]);

        $response->assertRedirect(route('admin.layanan.index'));
        $response->assertSessionHas('success', 'Data layanan berhasil diperbarui!');

        $this->assertDatabaseHas('layanan', [
            'id' => $layanan->id,
            'nama_layanan' => 'Nama Baru Yang Direvisi',
        ]);
    }

    public function test_admin_can_toggle_layanan_status(): void
    {
        $layanan = Layanan::create(['nama_layanan' => 'Layanan Uji Toggle', 'status_aktif' => true]);

        // Toggle dari aktif ke nonaktif
        $response = $this->actingAs($this->adminUser)->patch(route('admin.layanan.toggle-status', $layanan));
        $response->assertRedirect(route('admin.layanan.index'));
        $response->assertSessionHas('success');

        $this->assertDatabaseHas('layanan', [
            'id' => $layanan->id,
            'status_aktif' => 0,
        ]);

        // Toggle balik dari nonaktif ke aktif
        $this->actingAs($this->adminUser)->patch(route('admin.layanan.toggle-status', $layanan));

        $this->assertDatabaseHas('layanan', [
            'id' => $layanan->id,
            'status_aktif' => 1,
        ]);
    }

    public function test_admin_cannot_delete_layanan_with_tickets(): void
    {
        $layanan = Layanan::create(['nama_layanan' => 'Layanan Dengan Tiket', 'status_aktif' => true]);

        Ticket::create([
            'nomor_wa' => '081234567890',
            'keluhan' => 'Keluhan terkait layanan ini',
            'id_layanan' => $layanan->id,
            'status' => 'open',
        ]);

        $response = $this->actingAs($this->adminUser)->delete(route('admin.layanan.destroy', $layanan));

        $response->assertRedirect(route('admin.layanan.index'));
        $response->assertSessionHas('error');

        $this->assertDatabaseHas('layanan', [
            'id' => $layanan->id,
        ]);
    }

    public function test_admin_can_delete_layanan_without_tickets(): void
    {
        $layanan = Layanan::create(['nama_layanan' => 'Layanan Tanpa Tiket', 'status_aktif' => true]);

        $response = $this->actingAs($this->adminUser)->delete(route('admin.layanan.destroy', $layanan));

        $response->assertRedirect(route('admin.layanan.index'));
        $response->assertSessionHas('success');

        $this->assertDatabaseMissing('layanan', [
            'id' => $layanan->id,
        ]);
    }

    public function test_guest_cannot_access_layanan_management(): void
    {
        auth()->logout();
        $response = $this->get(route('admin.layanan.index'));
        $response->assertRedirect(route('login'));
    }
}
