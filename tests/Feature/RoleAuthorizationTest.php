<?php

namespace Tests\Feature;

use App\Models\BidangStaf;
use App\Models\Layanan;
use App\Models\Ticket;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class RoleAuthorizationTest extends TestCase
{
    use RefreshDatabase;

    protected User $adminUser;
    protected User $frontDeskUser;
    protected User $stafUser;
    protected User $otherStafUser;
    protected Layanan $layanan;
    protected Layanan $otherLayanan;
    protected Ticket $openTicket;
    protected Ticket $stafTicket;

    protected function setUp(): void
    {
        parent::setUp();

        $bidang = BidangStaf::create([
            'nama_bidang' => 'Bidang Jaringan',
        ]);

        $this->adminUser = User::factory()->create([
            'name' => 'Admin PINTAS',
            'role' => 'admin',
            'email' => 'admin-auth@pintas.com',
        ]);

        $this->frontDeskUser = User::factory()->create([
            'name' => 'Front Desk PINTAS',
            'role' => 'front_desk',
            'email' => 'fd-auth@pintas.com',
        ]);

        $this->stafUser = User::factory()->create([
            'name' => 'Staf Satu',
            'role' => 'staf_bidang',
            'bidang_id' => $bidang->id,
            'email' => 'staf1-auth@pintas.com',
        ]);

        $this->otherStafUser = User::factory()->create([
            'name' => 'Staf Dua',
            'role' => 'staf_bidang',
            'bidang_id' => $bidang->id,
            'email' => 'staf2-auth@pintas.com',
        ]);

        $this->layanan = Layanan::create([
            'nama_layanan' => 'Jaringan & Internet',
            'status_aktif' => true,
        ]);

        $this->otherLayanan = Layanan::create([
            'nama_layanan' => 'Aplikasi Web',
            'status_aktif' => true,
        ]);

        $this->openTicket = Ticket::create([
            'nomor_wa' => '081200000001',
            'nama_pemohon' => 'Pelapor Open',
            'keluhan' => 'WiFi kantor mati total',
            'id_layanan' => $this->layanan->id,
            'status' => 'open',
        ]);

        $this->stafTicket = Ticket::create([
            'user_id' => $this->stafUser->id,
            'nomor_wa' => '081200000002',
            'nama_pemohon' => 'Pelapor Progress',
            'keluhan' => 'Email dinas tidak bisa login',
            'id_layanan' => $this->layanan->id,
            'status' => 'progress',
            'assigned_at' => now(),
        ]);
    }

    public function test_guest_is_redirected_to_login_when_accessing_protected_routes(): void
    {
        $this->get(route('admin.dashboard'))->assertRedirect(route('login'));
        $this->get(route('frontdesk.dashboard'))->assertRedirect(route('login'));
        $this->get(route('staf.dashboard'))->assertRedirect(route('login'));
        $this->get('/')->assertRedirect(route('login'));
    }

    public function test_authenticated_users_are_redirected_from_login_and_root_to_their_dashboard(): void
    {
        $this->actingAs($this->adminUser)->get(route('login'))->assertRedirect(route('admin.dashboard'));
        $this->actingAs($this->adminUser)->get('/')->assertRedirect(route('admin.dashboard'));

        $this->actingAs($this->frontDeskUser)->get(route('login'))->assertRedirect(route('frontdesk.dashboard'));
        $this->actingAs($this->frontDeskUser)->get('/')->assertRedirect(route('frontdesk.dashboard'));

        $this->actingAs($this->stafUser)->get(route('login'))->assertRedirect(route('staf.dashboard'));
        $this->actingAs($this->stafUser)->get('/')->assertRedirect(route('staf.dashboard'));
    }

    public function test_admin_can_access_admin_routes_but_is_forbidden_from_frontdesk_and_staf_routes(): void
    {
        $this->actingAs($this->adminUser)->get(route('admin.dashboard'))->assertStatus(200);
        $this->actingAs($this->adminUser)->get(route('admin.users.index'))->assertStatus(200);

        // Frontdesk routes must return 403
        $this->actingAs($this->adminUser)->get(route('frontdesk.dashboard'))->assertStatus(403);
        $this->actingAs($this->adminUser)->get(route('frontdesk.monitoring'))->assertStatus(403);
        $this->actingAs($this->adminUser)->get(route('frontdesk.ruang-kerja'))->assertStatus(403);
        $this->actingAs($this->adminUser)->get(route('frontdesk.tickets.chat', $this->openTicket))->assertStatus(403);
        $this->actingAs($this->adminUser)->post(route('frontdesk.tickets.ambil', $this->openTicket))->assertStatus(403);

        // Staf routes must return 403
        $this->actingAs($this->adminUser)->get(route('staf.dashboard'))->assertStatus(403);
        $this->actingAs($this->adminUser)->get(route('staf.tiket-saya'))->assertStatus(403);
        $this->actingAs($this->adminUser)->get(route('staf.tickets.chat', $this->openTicket))->assertStatus(403);
        $this->actingAs($this->adminUser)->post(route('staf.tickets.ambil', $this->openTicket))->assertStatus(403);
        $this->actingAs($this->adminUser)->post(route('staf.tickets.ubah-layanan', $this->openTicket), [
            'id_layanan' => $this->otherLayanan->id,
        ])->assertStatus(403);
    }

    public function test_front_desk_can_access_frontdesk_routes_but_is_forbidden_from_admin_and_staf_routes(): void
    {
        $this->actingAs($this->frontDeskUser)->get(route('frontdesk.dashboard'))->assertStatus(200);
        $this->actingAs($this->frontDeskUser)->get(route('frontdesk.monitoring'))->assertStatus(200);

        // Admin routes must return 403
        $this->actingAs($this->frontDeskUser)->get(route('admin.dashboard'))->assertStatus(403);
        $this->actingAs($this->frontDeskUser)->get(route('admin.users.index'))->assertStatus(403);
        $this->actingAs($this->frontDeskUser)->get(route('admin.bidang.index'))->assertStatus(403);
        $this->actingAs($this->frontDeskUser)->get(route('admin.layanan.index'))->assertStatus(403);
        $this->actingAs($this->frontDeskUser)->get(route('admin.reports.index'))->assertStatus(403);
        $this->actingAs($this->frontDeskUser)->post(route('admin.users.store'), [
            'name' => 'Hacker',
            'email' => 'hacker@pintas.com',
            'password' => 'password123',
            'role' => 'admin',
        ])->assertStatus(403);

        // Staf routes must return 403
        $this->actingAs($this->frontDeskUser)->get(route('staf.dashboard'))->assertStatus(403);
        $this->actingAs($this->frontDeskUser)->get(route('staf.tiket-saya'))->assertStatus(403);
        $this->actingAs($this->frontDeskUser)->post(route('staf.tickets.ubah-layanan', $this->openTicket), [
            'id_layanan' => $this->otherLayanan->id,
        ])->assertStatus(403);
    }

    public function test_staf_bidang_can_access_staf_routes_and_ubah_layanan_but_is_forbidden_from_admin_and_frontdesk_routes(): void
    {
        $this->actingAs($this->stafUser)->get(route('staf.dashboard'))->assertStatus(200);
        $this->actingAs($this->stafUser)->get(route('staf.tiket-saya'))->assertStatus(200);

        // Staf can update layanan via their own endpoint
        $this->actingAs($this->stafUser)
            ->post(route('staf.tickets.ubah-layanan', $this->openTicket), [
                'id_layanan' => $this->otherLayanan->id,
            ])
            ->assertRedirect();
        $this->assertDatabaseHas('tickets', [
            'id' => $this->openTicket->id,
            'id_layanan' => $this->otherLayanan->id,
        ]);

        // Admin routes must return 403
        $this->actingAs($this->stafUser)->get(route('admin.dashboard'))->assertStatus(403);
        $this->actingAs($this->stafUser)->get(route('admin.users.index'))->assertStatus(403);
        $this->actingAs($this->stafUser)->get(route('admin.reports.index'))->assertStatus(403);

        // Frontdesk routes must return 403
        $this->actingAs($this->stafUser)->get(route('frontdesk.dashboard'))->assertStatus(403);
        $this->actingAs($this->stafUser)->get(route('frontdesk.monitoring'))->assertStatus(403);
        $this->actingAs($this->stafUser)->get(route('frontdesk.ruang-kerja'))->assertStatus(403);
        $this->actingAs($this->stafUser)->post(route('frontdesk.tickets.tarik', $this->stafTicket))->assertStatus(403);
        $this->actingAs($this->stafUser)->post(route('frontdesk.tickets.ubah-layanan', $this->openTicket), [
            'id_layanan' => $this->layanan->id,
        ])->assertStatus(403);
    }

    public function test_cross_role_json_polling_endpoints_return_403(): void
    {
        $this->actingAs($this->stafUser)->getJson(route('admin.check-updates'))->assertStatus(403);
        $this->actingAs($this->stafUser)->getJson(route('frontdesk.check-updates'))->assertStatus(403);
        $this->actingAs($this->stafUser)->getJson(route('frontdesk.monitoring.check-updates'))->assertStatus(403);

        $this->actingAs($this->frontDeskUser)->getJson(route('admin.check-updates'))->assertStatus(403);
        $this->actingAs($this->frontDeskUser)->getJson(route('staf.check-updates'))->assertStatus(403);

        $this->actingAs($this->adminUser)->getJson(route('frontdesk.check-updates'))->assertStatus(403);
        $this->actingAs($this->adminUser)->getJson(route('staf.check-updates'))->assertStatus(403);
    }

    public function test_same_role_colleague_cannot_disposisi_or_resolve_another_staf_ticket(): void
    {
        $this->actingAs($this->otherStafUser)
            ->post(route('staf.tickets.selesai', $this->stafTicket))
            ->assertRedirect();

        $this->assertDatabaseHas('tickets', [
            'id' => $this->stafTicket->id,
            'user_id' => $this->stafUser->id,
            'status' => 'progress',
        ]);
    }
}
