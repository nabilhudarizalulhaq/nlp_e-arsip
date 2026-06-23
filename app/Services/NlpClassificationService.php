<?php

namespace App\Services;

class NlpClassificationService
{
    private array $stopwords = [
        'yang','dan','di','ke','dari','untuk','dengan','atau','pada','adalah',
        'ini','itu','dalam','sebagai','kami','saya','anda','mohon','agar',
        'dapat','telah','akan','atas','oleh','karena','kepada','serta',
        'sehubungan','berdasarkan','tersebut','desa','surat'
    ];

    private array $references = [
        'Keterangan' => [
            'keterangan domisili penduduk warga alamat tempat tinggal identitas menerangkan tidak mampu usaha kelahiran kematian penghasilan belum menikah'
        ],
        'Pengantar' => [
            'pengantar rt rw kecamatan rekomendasi pembuatan ktp kk skck administrasi warga dokumen kependudukan pindah datang'
        ],
        'Perizinan' => [
            'izin kegiatan keramaian usaha bangunan lingkungan acara penggunaan fasilitas mendirikan usaha mikro hajatan'
        ],
        'Permohonan' => [
            'permohonan bantuan pengajuan permintaan fasilitas pelayanan administrasi keringanan dana renovasi sosial pemerintah'
        ],
        'Lainnya' => [
            'dokumen umum pemberitahuan undangan laporan informasi administrasi lainnya'
        ],
    ];

    public function classify(string $text): array
    {
        $inputTokens = $this->preprocess($text);

        $documents = [];
        $documents['INPUT'] = $inputTokens;

        foreach ($this->references as $category => $refs) {
            $documents[$category] = $this->preprocess(implode(' ', $refs));
        }

        $idf = $this->calculateIdf($documents);
        $inputVector = $this->tfidfVector($inputTokens, $idf);

        $scores = [];

        foreach ($this->references as $category => $refs) {
            $refTokens = $documents[$category];
            $refVector = $this->tfidfVector($refTokens, $idf);
            $scores[$category] = $this->cosineSimilarity($inputVector, $refVector);
        }

        arsort($scores);

        $category = array_key_first($scores) ?: 'Lainnya';
        $confidence = round(($scores[$category] ?? 0) * 100, 2);

        return [
            'category' => $category,
            'confidence' => $confidence,
            'status' => $confidence >= 45 ? 'Terklasifikasi' : 'Review Manual',
            'preprocessed_text' => implode(' ', $inputTokens),
            'tokens' => $inputTokens,
            'scores' => collect($scores)
                ->map(fn ($score, $cat) => [
                    'category' => $cat,
                    'score' => round($score * 100, 2),
                ])
                ->values()
                ->toArray(),
        ];
    }

    private function preprocess(string $text): array
    {
        $text = strtolower($text);
        $text = preg_replace('/[^a-zA-Z\s]/', ' ', $text);
        $text = preg_replace('/\s+/', ' ', trim($text));

        $tokens = explode(' ', $text);

        $tokens = array_filter($tokens, function ($token) {
            return strlen($token) > 2 && ! in_array($token, $this->stopwords, true);
        });

        return array_values(array_map(fn ($token) => $this->stem($token), $tokens));
    }

    private function stem(string $word): string
    {
        foreach (['meng','meny','men','mem','me','ber','ter','se','di','ke','pe'] as $prefix) {
            if (str_starts_with($word, $prefix) && strlen($word) > strlen($prefix) + 3) {
                $word = substr($word, strlen($prefix));
                break;
            }
        }

        foreach (['kan','an','i','nya','lah','kah'] as $suffix) {
            if (str_ends_with($word, $suffix) && strlen($word) > strlen($suffix) + 3) {
                $word = substr($word, 0, -strlen($suffix));
                break;
            }
        }

        return $word;
    }

    private function calculateIdf(array $documents): array
    {
        $totalDocuments = count($documents);
        $terms = [];

        foreach ($documents as $tokens) {
            foreach (array_unique($tokens) as $token) {
                $terms[$token] = ($terms[$token] ?? 0) + 1;
            }
        }

        $idf = [];

        foreach ($terms as $term => $df) {
            $idf[$term] = log(($totalDocuments + 1) / ($df + 1)) + 1;
        }

        return $idf;
    }

    private function tfidfVector(array $tokens, array $idf): array
    {
        $vector = [];
        $totalTokens = count($tokens);

        if ($totalTokens === 0) {
            return [];
        }

        foreach ($tokens as $token) {
            $tf = count(array_filter($tokens, fn ($t) => $t === $token)) / $totalTokens;
            $vector[$token] = $tf * ($idf[$token] ?? 0);
        }

        return $vector;
    }

    private function cosineSimilarity(array $a, array $b): float
    {
        $terms = array_unique(array_merge(array_keys($a), array_keys($b)));

        $dot = 0;
        $normA = 0;
        $normB = 0;

        foreach ($terms as $term) {
            $x = $a[$term] ?? 0;
            $y = $b[$term] ?? 0;

            $dot += $x * $y;
            $normA += $x ** 2;
            $normB += $y ** 2;
        }

        if ($normA == 0 || $normB == 0) {
            return 0;
        }

        return $dot / (sqrt($normA) * sqrt($normB));
    }
}