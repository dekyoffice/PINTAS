<?php

use App\Http\Controllers\Api\ActivityLogController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\BidangController;
use App\Http\Controllers\Api\DashboardController;
use App\Http\Controllers\Api\LayananController;
use App\Http\Controllers\Api\MiscController;
use App\Http\Controllers\Api\NotificationController;
use App\Http\Controllers\Api\TicketController;
use App\Http\Controllers\Api\UploadController;
use App\Http\Controllers\Api\UserController;
use App\Http\Controllers\Api\WhatsAppWebhookController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| API Routes
|--------------------------------------------------------------------------
|
| Endpoint webhook WhatsApp (dipakai aplikasi web) dan endpoint REST yang
| dipakai aplikasi mobile PINTAS. Keduanya berbagi database yang sama.
|
*/

Route::post('/webhook/whatsapp', [WhatsAppWebhookController::class, 'handle'])->name('api.webhook.whatsapp');

Route::post('/login', [AuthController::class, 'login']);

Route::middleware('auth:api')->group(function () {
    Route::get('/me', [AuthController::class, 'me']);
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::put('/me/password', [AuthController::class, 'changePassword']);

    // Dashboard
    Route::get('/dashboard/summary', [DashboardController::class, 'summary']);
    Route::get('/dashboard/daily', [DashboardController::class, 'daily']);
    Route::get('/dashboard/weekly', [DashboardController::class, 'weekly']);
    Route::get('/dashboard/monthly', [DashboardController::class, 'monthly']);
    Route::get('/dashboard/yearly', [DashboardController::class, 'yearly']);
    Route::get('/dashboard/categories', [DashboardController::class, 'categories']);
    Route::get('/dashboard/team-performance', [DashboardController::class, 'teamPerformance']);
    Route::get('/dashboard/user-performance', [DashboardController::class, 'userPerformance']);
    Route::get('/dashboard/overview', [DashboardController::class, 'overview']);
    Route::get('/dashboard/bidang/{bidang}', [DashboardController::class, 'bidang']);

    // Tiket & percakapan
    Route::get('/tickets', [TicketController::class, 'index']);
    Route::get('/tickets/{ticket}', [TicketController::class, 'show']);
    Route::put('/tickets/{ticket}', [TicketController::class, 'update']);
    Route::post('/tickets/{ticket}/takeover', [TicketController::class, 'takeover']);
    Route::post('/tickets/{ticket}/transfer', [TicketController::class, 'transfer']);
    Route::post('/tickets/{ticket}/close', [TicketController::class, 'close']);
    Route::post('/tickets/{ticket}/return', [TicketController::class, 'returnToQueue']);
    Route::get('/tickets/{ticket}/messages', [TicketController::class, 'messages']);
    Route::post('/tickets/{ticket}/messages', [TicketController::class, 'sendMessage']);
    Route::post('/tickets/{ticket}/labels', [TicketController::class, 'attachLabels']);
    Route::delete('/tickets/{ticket}/labels/{label}', [TicketController::class, 'detachLabel']);

    // Master bidang
    Route::get('/bidang', [BidangController::class, 'index']);
    Route::get('/bidang/{bidang}', [BidangController::class, 'show']);
    Route::post('/bidang', [BidangController::class, 'store']);
    Route::put('/bidang/{bidang}', [BidangController::class, 'update']);
    Route::delete('/bidang/{bidang}', [BidangController::class, 'destroy']);

    // Master layanan (dibaca mobile sebagai kategori) & label
    Route::get('/categories', [LayananController::class, 'index']);
    Route::post('/categories', [LayananController::class, 'store']);
    Route::put('/categories/{layanan}', [LayananController::class, 'update']);
    Route::delete('/categories/{layanan}', [LayananController::class, 'destroy']);
    Route::get('/labels', [LayananController::class, 'labels']);

    // Master pengguna
    Route::get('/users', [UserController::class, 'index']);
    Route::post('/users', [UserController::class, 'store']);
    Route::put('/users/{user}', [UserController::class, 'update']);
    Route::delete('/users/{user}', [UserController::class, 'destroy']);

    // Tim (dipetakan ke bidang_staf)
    Route::get('/tims', [MiscController::class, 'tims']);
    Route::get('/tims/{bidang}', [MiscController::class, 'tim']);
    Route::post('/tims', [MiscController::class, 'storeTim']);
    Route::put('/tims/{bidang}', [MiscController::class, 'updateTim']);
    Route::delete('/tims/{bidang}', [MiscController::class, 'destroyTim']);

    // Notifikasi internal
    Route::get('/notifications', [NotificationController::class, 'index']);
    Route::post('/notifications/read-all', [NotificationController::class, 'markAllRead']);
    Route::post('/notifications/{notification}/read', [NotificationController::class, 'markRead']);
    Route::delete('/notifications/{notification}', [NotificationController::class, 'destroy']);
    Route::delete('/notifications', [NotificationController::class, 'clear']);

    // Log aktivitas
    Route::get('/activity-logs', [ActivityLogController::class, 'index']);
    Route::get('/activity-logs/export', [ActivityLogController::class, 'export']);

    // Unggah lampiran
    Route::post('/upload', [UploadController::class, 'store']);

    // Data pendukung yang belum dimiliki aplikasi web (dikembalikan kosong
    // agar layar mobile tetap berjalan tanpa error).
    Route::get('/priorities', [MiscController::class, 'priorities']);
    Route::get('/quick-replies', [MiscController::class, 'quickReplies']);
    Route::get('/chatbot-messages', [MiscController::class, 'chatbotMessages']);
    Route::get('/chatbot-settings', [MiscController::class, 'chatbotSettings']);
    Route::put('/chatbot-settings', [MiscController::class, 'updateChatbotSettings']);
});
