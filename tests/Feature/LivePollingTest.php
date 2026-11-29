<?php

namespace Tests\Feature;

use App\Models\BidangStaf;
use App\Models\Layanan;
use App\Models\Ticket;
use App\Models\User;
use App\Models\WaLog;
use App\Models\NotifikasiInternal;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class LivePollingTest extends TestCase
{
    use RefreshDatabase;

    protected User $adminUser;
    protected User $frontDeskUser;
    protected User $stafUser;
    protected Layanan $layanan;
    protected Ticket $ticket;

    protected function setUp(): void
    {
        parent::setUp();

        $bidang = BidangStaf::create([
            'nama_bidang' => 'Bidang Aplikasi & Informatika',
        ]);

        $this->adminUser = User::factory()->create([
            'name' => 'Administrator Utama',
            'role' => 'admin',
            'email' => 'admin@pintas.com',
        ]);

        $this->frontDeskUser = User::factory()->create([
            'name' => 'Petugas Front Desk',
            'role' => 'front_desk',
            'email' => 'frontdesk@pintas.com',
        ]);

        $this->stafUser = User::factory()->create([
            'name' => 'Staf Lapangan',
            'role' => 'staf_bidang',
            'bidang_id' => $bidang->id,
            'email' => 'staf@pintas.com',
        ]);

        $this->layanan = Layanan::create([
            'nama_layanan' => 'Perangkat Lunak',
            'status_aktif' => true,
        ]);

        $this->ticket = Ticket::create([
            'user_id' => $this->stafUser->id,
            'nomor_wa' => '081234567890',
            'nama_pemohon' => 'Andi Pratama',
            'keluhan' => 'Koneksi aplikasi error tidak bisa login',
            'id_layanan' => $this->layanan->id,
            'status' => 'progress',
            'assigned_at' => now(),
        ]);
    }

    /**
     * Test live-messages endpoint Front Desk mengembalikan delta pesan
     */
    public function test_frontdesk_can_fetch_live_chat_delta_messages(): void
    {
        $log1 = WaLog::create([
            'ticket_id' => $this->ticket->id,
            'sender_type' => 'pemohon',
            'message' => 'Pesan pertama',
        ]);

        $log2 = WaLog::create([
            'ticket_id' => $this->ticket->id,
            'sender_type' => 'pegawai',
            'message' => 'Pesan kedua dengan foto [FOTO:lampiran/bukti.jpg]',
        ]);

        $response = $this->actingAs($this->frontDeskUser)
            ->getJson(route('frontdesk.tickets.live-messages', [
                'ticket' => $this->ticket->id,
                'last_message_id' => $log1->id,
            ]));

        $response->assertStatus(200)
            ->assertJsonStructure([
                'ticket_status',
                'messages' => [
                    '*' => [
                        'id',
                        'sender_type',
                        'message',
                        'has_photo',
                        'photo_url',
                        'time',
                        'is_me',
                    ]
                ]
            ]);

        $data = $response->json();
        $this->assertEquals('progress', $data['ticket_status']);
        $this->assertCount(1, $data['messages']);
        $this->assertEquals($log2->id, $data['messages'][0]['id']);
        $this->assertTrue($data['messages'][0]['has_photo']);
        $this->assertEquals('Pesan kedua dengan foto', $data['messages'][0]['message']);
    }

    /**
     * Test live-messages endpoint Staf Bidang mengembalikan delta pesan
     */
    public function test_staf_can_fetch_live_chat_delta_messages(): void
    {
        $log = WaLog::create([
            'ticket_id' => $this->ticket->id,
            'sender_type' => 'pemohon',
            'message' => 'Pesan pertanyaan staf',
        ]);

        $response = $this->actingAs($this->stafUser)
            ->getJson(route('staf.tickets.live-messages', [
                'ticket' => $this->ticket->id,
                'last_message_id' => 0,
            ]));

        $response->assertStatus(200)
            ->assertJson([
                'ticket_status' => 'progress',
            ]);

        $this->assertCount(1, $response->json('messages'));
        $this->assertEquals($log->id, $response->json('messages.0.id'));
    }

    /**
     * Test Admin mutlak dilarang (403 Forbidden) mengakses endpoint live-messages chat
     */
    public function test_admin_is_strictly_forbidden_from_chat_live_messages(): void
    {
        // Frontdesk route
        $responseFrontdesk = $this->actingAs($this->adminUser)
            ->getJson(route('frontdesk.tickets.live-messages', [
                'ticket' => $this->ticket->id,
                'last_message_id' => 0,
            ]));

        $responseFrontdesk->assertStatus(403);

        // Staf route
        $responseStaf = $this->actingAs($this->adminUser)
            ->getJson(route('staf.tickets.live-messages', [
                'ticket' => $this->ticket->id,
                'last_message_id' => 0,
            ]));

        $responseStaf->assertStatus(403);
    }

    /**
     * Test polling updates untuk Front Desk Dashboard Umum & Tiket Saya
     */
    public function test_frontdesk_check_updates_returns_valid_kpi_and_new_tickets(): void
    {
        $openTicket = Ticket::create([
            'nomor_wa' => '089999999999',
            'nama_pemohon' => 'Budi Baru',
            'keluhan' => 'Layanan baru belum aktif',
            'id_layanan' => $this->layanan->id,
            'status' => 'open',
        ]);

        $response = $this->actingAs($this->frontDeskUser)
            ->getJson(route('frontdesk.check-updates', [
                'last_ticket_id' => $this->ticket->id,
            ]));

        $response->assertStatus(200)
            ->assertJsonStructure([
                'counts' => [
                    'total',
                    'total_today',
                    'open',
                    'progress',
                    'selesai_today',
                    'my_active',
                    'my_completed_today',
                ],
                'has_new',
                'new_tickets',
                'reopened_tickets',
                'my_active_tickets',
                'recent_service_updates',
                'recent_progress_updates',
            ]);

        $this->assertTrue($response->json('has_new'));
        $this->assertCount(1, $response->json('new_tickets'));
        $this->assertEquals($openTicket->id, $response->json('new_tickets.0.id'));
        $this->assertIsArray($response->json('my_active_tickets'));
        $this->assertIsArray($response->json('recent_service_updates'));
        $this->assertArrayHasKey('status', $response->json('recent_service_updates.0'));
        $this->assertArrayHasKey('staff_name', $response->json('recent_service_updates.0'));
        $this->assertArrayHasKey('staff_initials', $response->json('recent_service_updates.0'));
        $this->assertArrayHasKey('staff_bidang', $response->json('recent_service_updates.0'));
        $this->assertIsArray($response->json('recent_progress_updates'));
        $this->assertEquals($this->ticket->id, $response->json('recent_progress_updates.0.id'));
    }

    /**
     * Test polling updates untuk Front Desk Monitoring Staf Bidang
     */
    public function test_frontdesk_check_monitoring_updates_returns_active_tickets(): void
    {
        $response = $this->actingAs($this->frontDeskUser)
            ->getJson(route('frontdesk.monitoring.check-updates'));

        $response->assertStatus(200)
            ->assertJsonStructure([
                'counts' => [
                    'statTiketDiTanganStaf',
                    'statMendekatiBatasSla',
                    'statDitarikHariIni',
                ],
                'active_tickets',
            ]);

        $this->assertEquals(1, $response->json('counts.statTiketDiTanganStaf'));
        $this->assertCount(1, $response->json('active_tickets'));
        $this->assertEquals($this->ticket->id, $response->json('active_tickets.0.id'));
    }

    /**
     * Test polling updates untuk Staf Bidang Dashboard & Tiket Saya
     */
    public function test_staf_check_updates_returns_valid_counts_and_notifications(): void
    {
        NotifikasiInternal::create([
            'user_id' => $this->stafUser->id,
            'judul' => 'Penugasan Baru',
            'pesan' => 'Anda mendapatkan tugas tiket #99',
            'is_read' => false,
        ]);

        $response = $this->actingAs($this->stafUser)
            ->getJson(route('staf.check-updates', [
                'last_ticket_id' => 0,
            ]));

        $response->assertStatus(200)
            ->assertJsonStructure([
                'counts' => [
                    'total',
                    'open',
                    'claimed',
                    'tugas_saya',
                    'selesai_saya',
                    'unread_notif',
                ],
                'has_new',
                'new_tickets',
                'reopened_tickets',
                'my_active_tickets',
                'recent_service_updates',
                'recent_progress_updates',
                'has_new_assigned',
                'new_assigned_count',
            ]);

        $this->assertEquals(1, $response->json('counts.unread_notif'));
        $this->assertEquals(1, $response->json('counts.tugas_saya'));
        $this->assertCount(1, $response->json('my_active_tickets'));
        $this->assertEquals($this->ticket->id, $response->json('my_active_tickets.0.id'));
        $this->assertArrayHasKey('status', $response->json('recent_service_updates.0'));
        $this->assertArrayHasKey('staff_name', $response->json('recent_service_updates.0'));
        $this->assertIsArray($response->json('recent_progress_updates'));
        $this->assertEquals($this->ticket->id, $response->json('recent_progress_updates.0.id'));
    }

    /**
     * Test polling updates untuk Admin Dashboard (Strictly Read-Only)
     */
    public function test_admin_check_updates_returns_kpi_counts_and_tickets(): void
    {
        $response = $this->actingAs($this->adminUser)
            ->getJson(route('admin.check-updates', [
                'last_ticket_id' => 0,
            ]));

        $response->assertStatus(200)
            ->assertJsonStructure([
                'counts' => [
                    'totalTickets',
                    'totalOpen',
                    'totalProgress',
                    'totalSelesai',
                ],
                'has_new',
                'new_tickets' => [
                    '*' => [
                        'id',
                        'keluhan',
                        'nama_pemohon',
                        'nomor_wa',
                        'created_at_formatted',
                        'created_at_diff',
                        'nama_layanan',
                        'id_layanan',
                        'staff_name',
                        'staff_initials',
                        'staff_bidang',
                        'status',
                    ]
                ],
                'recent_service_updates',
            ]);

        // Verifikasi tidak ada tautan chat pada data new_tickets untuk admin (Read-Only)
        $newTickets = $response->json('new_tickets');
        if (!empty($newTickets)) {
            $this->assertArrayNotHasKey('chat_url', $newTickets[0]);
        }
    }

    /**
     * Test non-admin dilarang mengakses endpoint polling admin
     */
    public function test_non_admin_cannot_access_admin_check_updates(): void
    {
        $response = $this->actingAs($this->frontDeskUser)
            ->getJson(route('admin.check-updates'));

        $response->assertStatus(403);
    }

    /**
     * Test tampilan dashboard & monitoring memuat ID target sinkronisasi real-time
     */
    public function test_dashboards_render_realtime_target_ids(): void
    {
        $openTicket = Ticket::create([
            'nomor_wa' => '081111111111',
            'nama_pemohon' => 'Siti Open',
            'keluhan' => 'Kendala akses website',
            'id_layanan' => $this->layanan->id,
            'status' => 'open',
        ]);

        // 1. Staf Dashboard
        $stafRes = $this->actingAs($this->stafUser)->get(route('staf.dashboard'));
        $stafRes->assertStatus(200);
        $stafRes->assertSee('id="status-badge-' . $openTicket->id . '"', false);
        $stafRes->assertSee('id="action-cell-' . $openTicket->id . '"', false);
        $stafRes->assertSee('id="service-badge-' . $openTicket->id . '"', false);

        // 2. Frontdesk Dashboard
        $fdRes = $this->actingAs($this->frontDeskUser)->get(route('frontdesk.index'));
        $fdRes->assertStatus(200);
        $fdRes->assertSee('id="status-badge-' . $openTicket->id . '"', false);
        $fdRes->assertSee('id="action-cell-' . $openTicket->id . '"', false);
        $fdRes->assertSee('id="service-badge-' . $openTicket->id . '"', false);

        // 3. Frontdesk Monitoring
        $monRes = $this->actingAs($this->frontDeskUser)->get(route('frontdesk.monitoring'));
        $monRes->assertStatus(200);
        $monRes->assertSee('id="service-badge-' . $this->ticket->id . '"', false);
        $monRes->assertSee('id="staff-initial-' . $this->ticket->id . '"', false);
        $monRes->assertSee('id="staff-name-' . $this->ticket->id . '"', false);
        $monRes->assertSee('id="staff-bidang-' . $this->ticket->id . '"', false);
        $monRes->assertSee('id="sla-badge-' . $this->ticket->id . '"', false);
        $monRes->assertSee('id="sla-duration-' . $this->ticket->id . '"', false);
        $monRes->assertSee('id="recall-btn-' . $this->ticket->id . '"', false);

        // 4. Admin Dashboard (Read-Only)
        $adminRes = $this->actingAs($this->adminUser)->get(route('admin.dashboard'));
        $adminRes->assertStatus(200);
        $adminRes->assertSee('id="admin-staff-cell-' . $this->ticket->id . '"', false);
        $adminRes->assertSee('id="admin-status-badge-' . $this->ticket->id . '"', false);
        $adminRes->assertSee('id="admin-service-badge-' . $this->ticket->id . '"', false);
    }

    /**
     * Test recent_service_updates mencerminkan status selesai & perubahan kepemilikan staf
     */
    public function test_recent_service_updates_reflects_completed_and_disposisi_status(): void
    {
        $this->ticket->update(['status' => 'selesai']);

        $fdRes = $this->actingAs($this->frontDeskUser)
            ->getJson(route('frontdesk.check-updates', ['last_ticket_id' => 0]));
        $fdRes->assertStatus(200);
        $this->assertEquals('selesai', $fdRes->json('recent_service_updates.0.status'));

        $adminRes = $this->actingAs($this->adminUser)
            ->getJson(route('admin.check-updates', ['last_ticket_id' => 0]));
        $adminRes->assertStatus(200);
        $this->assertEquals('selesai', $adminRes->json('recent_service_updates.0.status'));
        $this->assertEquals($this->stafUser->name, html_entity_decode($adminRes->json('recent_service_updates.0.staff_name'), ENT_QUOTES));
    }
}
