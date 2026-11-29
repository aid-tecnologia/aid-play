import 'package:aid_play/features/lists/domain/playlist.dart';
import 'package:aid_play/features/lists/domain/playlist_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/memory_playlist_repository.dart';

void main() {
  test('cria lista privada e lista apenas as do usuário atual', () async {
    final repository = MemoryPlaylistRepository(currentUserId: 'user-a');
    final created = await repository.create(
      name: '  Notícias  ',
      visibility: PlaylistVisibility.private,
    );

    expect(created.name, 'Notícias');
    expect(created.userId, 'user-a');
    expect(created.visibility, PlaylistVisibility.private);
    expect(created.visibility.wireName, 'private');

    final mine = await repository.listMine();
    expect(mine, hasLength(1));
    expect(mine.single.id, created.id);

    repository.signIn('user-b');
    expect(await repository.listMine(), isEmpty);
  });

  test('altera visibilidade pública e privada', () async {
    final repository = MemoryPlaylistRepository();
    final playlist = await repository.create(
      name: 'Esportes',
      visibility: PlaylistVisibility.private,
    );

    final public = await repository.setVisibility(
      playlist.id,
      PlaylistVisibility.public,
    );
    expect(public.visibility, PlaylistVisibility.public);
    expect(public.visibility.wireName, 'public');
    expect((await repository.listMine()).single.visibility.wireName, 'public');

    final private = await repository.setVisibility(
      playlist.id,
      PlaylistVisibility.private,
    );
    expect(private.visibility.wireName, 'private');
  });

  test('adiciona canal com unicidade e posição sequencial', () async {
    final repository = MemoryPlaylistRepository();
    final playlist = await repository.create(
      name: 'Filmes',
      visibility: PlaylistVisibility.private,
    );

    await repository.addChannel(playlist.id, 'channel-1');
    await repository.addChannel(playlist.id, 'channel-2');

    final channels = await repository.channels(playlist.id);
    expect(channels.map((entry) => entry.channelId), [
      'channel-1',
      'channel-2',
    ]);
    expect(channels.map((entry) => entry.position), [0, 1]);

    await expectLater(
      repository.addChannel(playlist.id, 'channel-1'),
      throwsA(isA<PlaylistChannelExistsException>()),
    );
    expect(await repository.channels(playlist.id), hasLength(2));
  });

  test('remove canal e exclui lista em cascata', () async {
    final repository = MemoryPlaylistRepository();
    final playlist = await repository.create(
      name: 'Documentários',
      visibility: PlaylistVisibility.public,
    );
    await repository.addChannel(playlist.id, 'channel-1');
    await repository.addChannel(playlist.id, 'channel-2');

    await repository.removeChannel(playlist.id, 'channel-1');
    expect((await repository.channels(playlist.id)).map((e) => e.channelId), [
      'channel-2',
    ]);

    await repository.delete(playlist.id);
    expect(await repository.listMine(), isEmpty);
    expect(repository.channelsOf(playlist.id), isEmpty);
    expect(repository.items, isEmpty);
  });

  test('sem sessão lança exceção com chave ARB loginRequired', () async {
    final repository = MemoryPlaylistRepository();
    repository.signIn(null);

    expect(
      repository.listMine(),
      throwsA(
        isA<PlaylistAuthException>().having(
          (error) => error.messageKey,
          'messageKey',
          'loginRequired',
        ),
      ),
    );
    expect(() => repository.watchMine(), throwsA(isA<PlaylistAuthException>()));
  });

  test('outro usuário não altera lista alheia', () async {
    final repository = MemoryPlaylistRepository();
    final playlist = await repository.create(
      name: 'Privada',
      visibility: PlaylistVisibility.private,
    );
    repository.signIn('user-b');

    expect(
      repository.rename(playlist.id, 'Hackeada'),
      throwsA(isA<PlaylistPermissionException>()),
    );
    expect(
      repository.addChannel(playlist.id, 'channel-1'),
      throwsA(isA<PlaylistPermissionException>()),
    );
    expect(repository.items.single.name, 'Privada');
  });

  test('modelos convertem de/para o wire do Supabase', () {
    final playlist = Playlist.fromJson({
      'id': 'p-1',
      'user_id': 'user-a',
      'name': 'Lista',
      'visibility': 'public',
      'created_at': '2026-11-29T12:00:00Z',
    });
    expect(playlist.visibility, PlaylistVisibility.public);
    expect(playlist.toJson()['visibility'], 'public');
    expect(playlist.createdAt, DateTime.utc(2026, 11, 29, 12));

    final channel = PlaylistChannel.fromJson({
      'playlist_id': 'p-1',
      'channel_id': 'channel-1',
      'position': 3,
    });
    expect(channel.position, 3);
    expect(channel.toJson()['channel_id'], 'channel-1');
  });
}
