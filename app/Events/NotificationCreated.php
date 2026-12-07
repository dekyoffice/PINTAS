<?php

namespace App\Events;

use App\Models\NotifikasiInternal;
use App\Support\ApiPresenter;
use Illuminate\Broadcasting\PrivateChannel;
use Illuminate\Contracts\Broadcasting\ShouldBroadcastNow;
use Illuminate\Foundation\Events\Dispatchable;
use Illuminate\Queue\SerializesModels;

class NotificationCreated implements ShouldBroadcastNow
{
    use Dispatchable;
    use SerializesModels;

    public function __construct(
        public NotifikasiInternal $notification,
    ) {}

    public function broadcastOn(): array
    {
        return [new PrivateChannel('users.'.$this->notification->user_id)];
    }

    public function broadcastWith(): array
    {
        return [
            'notification' => ApiPresenter::notification($this->notification),
        ];
    }
}
