# Fork local de `video_player_android` 2.13.0

Cópia mínima do pacote publicado (`https://pub.dev/packages/video_player_android`),
com **uma única alteração** no código Android: habilitar o fallback de decodificador
do ExoPlayer. Os testes Java e o diretório `example/` do pacote original não foram
incluídos (não são necessários para compilar o app).

## Motivo

Em aparelhos com chipset MediaTek (ex.: M8 4G, Android 10/API 29), o decodificador
de hardware `OMX.MTK.VIDEO.DECODER.AVC` falha no `MediaCodec.start()`:

```text
MediaCodecRenderer: Failed to initialize decoder: OMX.MTK.VIDEO.DECODER.AVC
java.lang.IllegalArgumentException: start failed
MediaCodecVideoRenderer: Video codec error
```

O `video_player_android` cria o player com `ExoPlayer.Builder(context)` e o
`DefaultRenderersFactory` padrão. Por padrão, o ExoPlayer **não tenta outros
decodificadores** quando o preferido falha, então a reprodução termina em erro
mesmo existindo um decodificador de software (`media.swcodec`) disponível.

## Patch aplicado

Em `TextureVideoPlayer.kt` e `PlatformViewVideoPlayer.kt`:

```kotlin
import androidx.media3.exoplayer.DefaultRenderersFactory
...
val builder = ExoPlayer.Builder(context)
builder.setRenderersFactory(
  DefaultRenderersFactory(context).setEnableDecoderFallback(true)
)
```

O hardware continua sendo tentado primeiro; o software só entra como fallback.

## Atualização

Ao atualizar `video_player`/`video_player_android`, substitua este diretório pela
nova versão do pacote e reaplique o patch acima. O teste
`app/test/features/player/android_decoder_fallback_test.dart` falha se o patch
desaparecer.
