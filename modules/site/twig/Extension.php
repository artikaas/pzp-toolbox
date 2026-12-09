<?php

namespace modules\site\twig;

use Craft;
use Twig\Extension\AbstractExtension;
use Twig\Extension\GlobalsInterface;
use Twig\TwigFunction;

/**
 * Twig-functie vite('src/js/app.js'): zet de <link>- en <script>-tags uit web/dist/.vite/manifest.json in de pagina.
 * Bouw de bundel met `npm run build` (of `npm run dev` voor bouwen bij elke wijziging).
 * Daarnaast de globale variabele `prototype` (false), zodat templates weten dat ze in Craft draaien.
 *
 * Twig-functie video(url): herkent een YouTube- of Vimeo-link en geeft platform, id, de embed-URL zonder
 * tracking (youtube-nocookie.com, Vimeo met dnt=1) en een voorbeeldbeeld terug, of null.
 */
class Extension extends AbstractExtension implements GlobalsInterface
{
    /** In Craft is 'prototype' altijd false; de statische prototype-build zet hem op true. */
    public function getGlobals(): array
    {
        return ['prototype' => false];
    }

    private ?array $manifest = null;

    public function getFunctions(): array
    {
        return [
            new TwigFunction('vite', [$this, 'vite'], ['is_safe' => ['html']]),
            new TwigFunction('video', [$this, 'video']),
        ];
    }

    public function vite(string $entry): string
    {
        $path = Craft::getAlias('@webroot/dist/.vite/manifest.json');
        if (!is_file($path)) {
            return Craft::$app->getConfig()->getGeneral()->devMode
                ? '<!-- vite: geen manifest gevonden, draai `npm run build` -->'
                : '';
        }

        $this->manifest ??= json_decode((string)file_get_contents($path), true) ?: [];
        $chunk = $this->manifest[$entry] ?? null;
        if (!$chunk) {
            return '';
        }

        $base = '/dist/';
        $tags = [];
        foreach ($chunk['css'] ?? [] as $css) {
            $tags[] = sprintf('<link rel="stylesheet" href="%s%s">', $base, $css);
        }
        $tags[] = sprintf('<script type="module" src="%s%s"></script>', $base, $chunk['file']);

        return implode("\n  ", $tags);
    }

    /**
     * @return array{platform: string, naam: string, id: string, embed: string, beeld: ?string}|null
     */
    public function video(?string $url): ?array
    {
        $url = trim((string)$url);
        if ($url === '') {
            return null;
        }

        if (preg_match('~(?:youtube(?:-nocookie)?\.com/(?:watch\?(?:[^#]*&)?v=|embed/|shorts/|live/|v/)|youtu\.be/)([A-Za-z0-9_-]{11})~i', $url, $m)) {
            $id = $m[1];
            return [
                'platform' => 'youtube',
                'naam' => 'YouTube',
                'id' => $id,
                'embed' => "https://www.youtube-nocookie.com/embed/{$id}?autoplay=1&rel=0",
                // Beeld van i.ytimg.com: geen cookies.
                'beeld' => "https://i.ytimg.com/vi/{$id}/hqdefault.jpg",
            ];
        }

        if (preg_match('~vimeo\.com/(?:video/|channels/[^/]+/|groups/[^/]+/videos/|showcase/\d+/video/)?(\d+)(?:/([0-9a-f]{6,}))?~i', $url, $m)) {
            $id = $m[1];
            $hash = $m[2] ?? null;
            if (!$hash && preg_match('~[?&]h=([0-9a-f]{6,})~i', $url, $h)) {
                $hash = $h[1];
            }
            return [
                'platform' => 'vimeo',
                'naam' => 'Vimeo',
                'id' => $id,
                'embed' => "https://player.vimeo.com/video/{$id}?dnt=1&autoplay=1" . ($hash ? "&h={$hash}" : ''),
                'beeld' => $this->vimeoBeeld($id, $hash),
            ];
        }

        return null;
    }

    /**
     * Voorbeeldbeeld van Vimeo via oEmbed, server-side opgehaald en 30 dagen bewaard (mislukt: 1 uur).
     * De bezoeker laadt alleen het beeld van i.vimeocdn.com, zonder cookies.
     */
    private function vimeoBeeld(string $id, ?string $hash): ?string
    {
        $cache = Craft::$app->getCache();
        $sleutel = 'pzp-vimeo-beeld-' . $id . ($hash ? '-' . $hash : '');
        $beeld = $cache->get($sleutel);
        if (is_string($beeld)) {
            return $beeld !== '' ? $beeld : null;
        }

        $beeld = '';
        try {
            $video = 'https://vimeo.com/' . $id . ($hash ? '/' . $hash : '');
            $antwoord = Craft::createGuzzleClient(['timeout' => 4, 'connect_timeout' => 3])
                ->get('https://vimeo.com/api/oembed.json', ['query' => ['url' => $video, 'width' => 640]]);
            $data = json_decode((string)$antwoord->getBody(), true);
            $beeld = is_array($data) ? (string)($data['thumbnail_url'] ?? '') : '';
        } catch (\Throwable $e) {
            Craft::warning("Vimeo-voorbeeld voor {$id} niet opgehaald: {$e->getMessage()}", __METHOD__);
        }

        $cache->set($sleutel, $beeld, $beeld !== '' ? 60 * 60 * 24 * 30 : 60 * 60);
        return $beeld !== '' ? $beeld : null;
    }
}
