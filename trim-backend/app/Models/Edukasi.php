<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Edukasi extends Model
{
    public const STATUS_AKTIF = 'aktif';

    public const STATUS_NONAKTIF = 'nonaktif';

    public const KATEGORI = ['Organik', 'Anorganik'];

    protected $table = 'edukasi';

    protected $primaryKey = 'id_edukasi';

    public $incrementing = true;

    protected $keyType = 'int';

    protected $fillable = [
        'id_pengurus',
        'judul',
        'kategori',
        'deskripsi',
        'status',
    ];

    protected function casts(): array
    {
        return [
            'created_at' => 'datetime',
            'updated_at' => 'datetime',
        ];
    }

    public function pengurus(): BelongsTo
    {
        return $this->belongsTo(Pengurus::class, 'id_pengurus', 'id_pengurus');
    }
}
