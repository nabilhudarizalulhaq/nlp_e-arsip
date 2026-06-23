<?php

// @formatter:off
// phpcs:ignoreFile
/**
 * A helper file for your Eloquent Models
 * Copy the phpDocs from this file to the correct Model,
 * And remove them from this file, to prevent double declarations.
 *
 * @author Barry vd. Heuvel <barryvdh@gmail.com>
 */


namespace App\Models{
/**
 * @property int $id
 * @property int|null $user_id
 * @property int|null $surat_id
 * @property string $description
 * @property \Illuminate\Support\Carbon|null $created_at
 * @property \Illuminate\Support\Carbon|null $updated_at
 * @property-read \App\Models\Surat|null $surat
 * @property-read \App\Models\User|null $user
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ActivityLog newModelQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ActivityLog newQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ActivityLog query()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ActivityLog whereCreatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ActivityLog whereDescription($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ActivityLog whereId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ActivityLog whereSuratId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ActivityLog whereUpdatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|ActivityLog whereUserId($value)
 */
	class ActivityLog extends \Eloquent {}
}

namespace App\Models{
/**
 * @property int $id
 * @property int $surat_id
 * @property string|null $file_path
 * @property string $status_arsip
 * @property \Illuminate\Support\Carbon|null $created_at
 * @property \Illuminate\Support\Carbon|null $updated_at
 * @property-read \App\Models\Surat $surat
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Arsip newModelQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Arsip newQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Arsip query()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Arsip whereCreatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Arsip whereFilePath($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Arsip whereId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Arsip whereStatusArsip($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Arsip whereSuratId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Arsip whereUpdatedAt($value)
 */
	class Arsip extends \Eloquent {}
}

namespace App\Models{
/**
 * @property int $id
 * @property int $surat_id
 * @property string|null $preprocessed_text
 * @property array<array-key, mixed>|null $tokens
 * @property array<array-key, mixed>|null $scores
 * @property string|null $predicted_category
 * @property float $confidence_score
 * @property \Illuminate\Support\Carbon|null $created_at
 * @property \Illuminate\Support\Carbon|null $updated_at
 * @property-read \App\Models\Surat $surat
 * @method static \Illuminate\Database\Eloquent\Builder<static>|NlpResult newModelQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|NlpResult newQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|NlpResult query()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|NlpResult whereConfidenceScore($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|NlpResult whereCreatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|NlpResult whereId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|NlpResult wherePredictedCategory($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|NlpResult wherePreprocessedText($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|NlpResult whereScores($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|NlpResult whereSuratId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|NlpResult whereTokens($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|NlpResult whereUpdatedAt($value)
 */
	class NlpResult extends \Eloquent {}
}

namespace App\Models{
/**
 * @property int $id
 * @property string $nomor_surat
 * @property string $nama_pemohon
 * @property string $jenis_surat
 * @property string $kategori
 * @property string $isi_surat
 * @property \Illuminate\Support\Carbon|null $tanggal_surat
 * @property float $confidence_score
 * @property string $status_klasifikasi
 * @property string|null $file_dokumen
 * @property int $user_id
 * @property \Illuminate\Support\Carbon|null $created_at
 * @property \Illuminate\Support\Carbon|null $updated_at
 * @property-read \Illuminate\Database\Eloquent\Collection<int, \App\Models\ActivityLog> $activityLogs
 * @property-read int|null $activity_logs_count
 * @property-read \App\Models\Arsip|null $arsip
 * @property-read \App\Models\NlpResult|null $nlpResult
 * @property-read \App\Models\User $user
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Surat newModelQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Surat newQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Surat query()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Surat whereConfidenceScore($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Surat whereCreatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Surat whereFileDokumen($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Surat whereId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Surat whereIsiSurat($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Surat whereJenisSurat($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Surat whereKategori($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Surat whereNamaPemohon($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Surat whereNomorSurat($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Surat whereStatusKlasifikasi($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Surat whereTanggalSurat($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Surat whereUpdatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|Surat whereUserId($value)
 */
	class Surat extends \Eloquent {}
}

namespace App\Models{
/**
 * @property int $id
 * @property string $name
 * @property string $email
 * @property \Illuminate\Support\Carbon|null $email_verified_at
 * @property string $password
 * @property string $role
 * @property bool $is_active
 * @property string|null $remember_token
 * @property \Illuminate\Support\Carbon|null $created_at
 * @property \Illuminate\Support\Carbon|null $updated_at
 * @property-read \Illuminate\Notifications\DatabaseNotificationCollection<int, \Illuminate\Notifications\DatabaseNotification> $notifications
 * @property-read int|null $notifications_count
 * @property-read \Illuminate\Database\Eloquent\Collection<int, \App\Models\Surat> $surat
 * @property-read int|null $surat_count
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User newModelQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User newQuery()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User query()
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereCreatedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereEmail($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereEmailVerifiedAt($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereId($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereIsActive($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereName($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User wherePassword($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereRememberToken($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereRole($value)
 * @method static \Illuminate\Database\Eloquent\Builder<static>|User whereUpdatedAt($value)
 */
	class User extends \Eloquent {}
}

