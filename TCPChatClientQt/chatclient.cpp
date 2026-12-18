#include "chatclient.h"
#include "Framing.h"
#include "Address.h"
#include "Retry.h"
#include "HandshakeError.h"
#include <QSaveFile>
#include <unordered_map>

#include <QDebug>

ChatClient::ChatClient(QObject *parent) : QObject(parent)
{
    connect(&vidPlay, &QMediaPlayer::metaDataChanged, this, [this]()
    {
        QSize size = vidPlay.metaData().value(QMediaMetaData::Resolution).toSize();
        if (size.width() > 0 && size.height() > 0 && vidPlay.source() == stagedSource && stagedType == MediaType::Video && !staged.isEmpty())
        {
            stagedSize = size;
            emit videoStaged(stagedSource, stagedSize);
        }
    });

    connect(this, &ChatClient::videoCached, this, [this](const QString& sender, const QUrl& url, qint64 timestamp, bool isHistory)
    {
        auto* player = new QMediaPlayer(this);

        connect(player, &QMediaPlayer::metaDataChanged, this, [this, player, sender, url, timestamp, isHistory, handled = false]() mutable
        {
            if (handled)
            {
                return;
            }

            QSize resolution = player->metaData().value(QMediaMetaData::Resolution).toSize();

            if (resolution.width() > 0 && resolution.height() > 0)
            {
                handled = true;
                emit videoReceived(sender, url, timestamp, isHistory, resolution);
                player->deleteLater();
            }
        });

        connect(player, &QMediaPlayer::errorOccurred, this, [player](QMediaPlayer::Error, const QString& errorString)
        {
            qWarning() << "Video loading error:" << errorString;
            player->deleteLater();
        });

        player->setSource(url);
    }, Qt::QueuedConnection);
}

void ChatClient::sendMessage(const QString &message)
{
    if (isConnected == false)
    {
        qWarning() << "Connection closed";
        return;
    }

    try
    {
        if (message == "/exit")
        {
            clientSocket.Shutdown(ShutBoth);
            return;
        }

        QByteArray text = message.toUtf8();

        {
            std::lock_guard<std::mutex> lock(outgoingMutex);
            outgoing.push({ SendType::Text, {}, text });
        }

        outgoingReady.notify_one();
    }

    catch (const SocketError& e)
    {
        if (e.code() == ConnShutdown)
        {
            qWarning() << "Connection closed";
        }

        else
        {
            qWarning() << e.what();
        }
    }

    catch (const std::length_error&)
    {
        qWarning() << "Message is too long";
    }
}

void ChatClient::stageImage(const QUrl& url)
{
    QFile file(url.toLocalFile());

    bool result = file.open(QIODevice::ReadOnly);

    if (result == false)
    {
        qWarning() << "Image cant be opened";
        return;
    }

    QByteArray data = file.readAll();

    stageBytes(data);
}

void ChatClient::stageVideo(const QUrl& url)
{
    QFile file(url.toLocalFile());

    bool result = file.open(QIODevice::ReadOnly);

    if (result == false || file.size() <= 0 || file.size() > maxFileSize)
    {
        qWarning() << "Video cant be opened";
        emit stageFailed("Video cant be opened");
        return;
    }

    QByteArray data = file.readAll();

    if (data.size() != file.size())
    {
        qWarning() << "Video size of read file isnt the same as opened";
        emit stageFailed("Wrong video size");
        return;
    }

    staged = data;
    stagedType = MediaType::Video;
    stagedSource = url;

    stagedSize.setHeight(0);
    stagedSize.setWidth(0);
    vidPlay.setSource(QUrl());

    vidPlay.setSource(url);
}

void ChatClient::stageFile(const QUrl& url)
{
    QMimeDatabase mimeD;
    QMimeType mimeT = mimeD.mimeTypeForFile(url.toLocalFile());

    if (mimeT.name().startsWith("image/"))
    {
        stageImage(url);
    }

    else if (mimeT.name().startsWith("video/"))
    {
        stageVideo(url);
    }

    else
    {
        emit stageFailed("Wrong type for staging");
    }
}

void ChatClient::stageBytes(const QByteArray& bytes)
{
    std::optional<UrlNSize> urlNsize = makeImageUrl(bytes);

    if (!urlNsize)
    {
        qWarning() << "Invalid url";
        return;
    }

    staged = bytes;
    stagedType = MediaType::Photo;

    emit stageChanged(urlNsize->url, urlNsize->size);
}

bool ChatClient::stageClipboard()
{
    QImage image = QGuiApplication::clipboard()->image();

    if (image.isNull())
    {
        return false;
    }

    QByteArray bytes;

    QBuffer buffer(&bytes);
    buffer.open(QIODevice::WriteOnly);

    image.save(&buffer, "PNG");

    buffer.close();
    stageBytes(bytes);

    return true;
}

bool ChatClient::saveImage(const QString& source, const QUrl& destination)
{
    int afterComma = source.indexOf(',') + 1;

    if (afterComma <= 0)
    {
        qWarning() << "Failed to find comma";
        return false;
    }

    QByteArray imageBytes = QByteArray::fromBase64(source.mid(afterComma).toLatin1());

    if (imageBytes.isEmpty())
    {
        qWarning() << "Failed to save: empty bytes";
        return false;
    }

    QSaveFile file(destination.toLocalFile());

    if (!file.open(QIODeviceBase::WriteOnly))
    {
        qWarning() << "Failed to open image for saving:" << file.errorString();
        return false;
    }

    qint64 written = file.write(imageBytes);

    if (written != imageBytes.size())
    {
        qWarning() << "Failed to write image:" << file.errorString();
        return false;
    }

    bool saved = file.commit();

    if (!saved)
    {
        qWarning() << "Failed to save image:" << file.errorString();
    }

    return saved;
}

bool ChatClient::saveVideo(const QUrl& source, const QUrl& destination)
{
    const QString sourcePath = QFileInfo(source.toLocalFile()).canonicalFilePath();
    const QString destinationPath = QFileInfo(destination.toLocalFile()).canonicalFilePath();

    if (!sourcePath.isEmpty() && !destinationPath.isEmpty() && sourcePath == destinationPath)
    {
        return true;
    }

    QFile origFile(source.toLocalFile());
    if (!origFile.open(QIODevice::ReadOnly))
    {
        qWarning() << "Failed to open video file for saving:" << origFile.errorString();
        return false;
    }

    QSaveFile file(destination.toLocalFile());

    if (!file.open(QIODeviceBase::WriteOnly))
    {
        qWarning() << "Failed to open video for saving:" << file.errorString();
        return false;
    }

    while (!origFile.atEnd())
    {
        QByteArray videoBytes = origFile.read(64 * 1024);

        if (videoBytes.isEmpty())
        {
            qWarning() << "Failed to read video bytes:" << origFile.errorString();
            return false;
        }

        qint64 written = file.write(videoBytes);

        if (written != videoBytes.size())
        {
            qWarning() << "Failed to write video bytes:" << file.errorString();
            return false;
        }
    }

    origFile.close();

    bool saved = file.commit();

    if (!saved)
    {
        qWarning() << "Failed to save video:" << file.errorString();
    }

    return saved;
}

QString ChatClient::fileSuffix(const QUrl& source)
{
    return QFileInfo(source.toLocalFile()).suffix();
}

void ChatClient::sendStaged()
{
    if (isConnected == false)
    {
        qWarning() << "Connection closed";
        return;
    }

    if (staged.isEmpty())
    {
        emit stageFailed("Staged is empty");
        return;
    }

    try
    {
        switch (stagedType)
        {
        case MediaType::Photo:
        {
            std::optional<UrlNSize> urlNsize = makeImageUrl(staged);

            if (!urlNsize)
            {
                qWarning() << "Invalid url";
                return;
            }

            emit imageSendStarted(urlNsize->url, urlNsize->size, static_cast<quint32>(staged.size()));
            break;
        }

        case MediaType::Video:
        {
            if (stagedSize.width() <= 0 || stagedSize.height() <= 0)
            {
                qWarning() << "Wrong video size";
                emit stageFailed("Wrong video size");
                return;
            }

            emit videoSendStarted(stagedSource, stagedSize, staged.size());
            break;
        }
        }

        {
            std::lock_guard<std::mutex> lock(outgoingMutex);
            outgoing.push( {SendType::Media, stagedType, staged} );
        }

        outgoingReady.notify_one();

        staged.clear();
        stagedSource.clear();
        emit stageChanged("", QSize());
    }

    catch (const SocketError& e)
    {
        if (e.code() == ConnShutdown)
        {
            qWarning() << "Connection closed";
            staged.clear();
            emit stageChanged("", QSize());
            emit imageFailed();
        }

        else
        {
            qWarning() << e.what();
            staged.clear();
            emit stageChanged("", QSize());
            emit imageFailed();
        }
    }

    catch (const std::length_error&)
    {
        qWarning() << "Message is too long";
        staged.clear();
        emit stageChanged("", QSize());
        emit imageFailed();
    }
}

void ChatClient::clearStaged()
{
    if (staged.isEmpty())
    {
        emit stageFailed("Staged is empty");
        return;
    }

    staged.clear();
    stagedSource.clear();
    emit stageChanged("", QSize());
}

ChatClient::~ChatClient()
{
    {
        std::lock_guard<std::mutex> lock(outgoingMutex);
        stopSending = true;
        outgoingReady.notify_one();
    }

    try
    {
        clientSocket.Shutdown(ShutBoth);
    }

    catch (...)
    {

    }

    if (sendThread.joinable())
    {
        sendThread.join();
    }

    if (clientThread.joinable())
    {
        clientThread.join();
    }
}

void ChatClient::connectToServer(const QString &address, const QString &nickname)
{
    if (clientThread.joinable())
    {
        return;
    }

    clientThread = std::thread(&ChatClient::receiveLoop, this, address.toStdString(), nickname.toStdString());
    sendThread = std::thread(&ChatClient::sendLoop, this);
}

void ChatClient::sendLoop()
{
    while (true)
    {
        std::unique_lock<std::mutex> lock(outgoingMutex);

        while (!stopSending && outgoing.empty())
        {
            outgoingReady.wait(lock);
        }

        if (stopSending)
        {
            return;
        }

        SendByType job = std::move(outgoing.front());
        outgoing.pop();
        lock.unlock();

        const std::string_view bytes(job.bytes.constData(), static_cast<std::size_t>(job.bytes.size()));

        switch (job.type)
        {
        case SendType::Text:
        {
            try
            {
                SendPacket(clientSocket, MessageType::CTS, bytes);
            }

            catch (const SocketError& e)
            {
                if (e.code() == ConnShutdown)
                {
                    qWarning() << "Connection closed";
                }

                else
                {
                    qWarning() << e.what();
                }
            }

            catch (const std::length_error&)
            {
                qWarning() << "Message is too long";
            }

            break;
        }

        case SendType::Media:
        {
            try
            {
                std::string encoded = EncodeHandshake(static_cast<uint8_t>(job.mediaType), EncodeUint32(static_cast<uint32_t>(bytes.size())));
                SendPacket(clientSocket, MessageType::FileBegin, encoded);

                quint32 totalSent = 0;
                for (size_t i = 0; i < bytes.size(); i += maxChunkSize)
                {
                    std::string_view chunk = bytes.substr(i, maxChunkSize);
                    SendPacket(clientSocket, MessageType::FileChunk, chunk);
                    totalSent += static_cast<quint32>(chunk.size());
                    emit imageProgressChanged(totalSent);
                }

                emit imageSent();
            }

            catch (const SocketError& e)
            {
                if (e.code() == ConnShutdown)
                {
                    qWarning() << "Connection closed";
                }

                else
                {
                    qWarning() << e.what();
                }

                emit imageFailed();
            }

            catch (const std::length_error&)
            {
                qWarning() << "Message is too long";
                emit imageFailed();
            }

            break;
        }

        default:
        {
            break;
        }
        }
    }
}

void ChatClient::receiveLoop(std::string address, std::string nickname)
{
	try
    {
        sockaddr_in serverAddr = MakeAddress(address, 5358);

		RetryVoid(
			[&]()
			{
                clientSocket.Connect(serverAddr);
			},
			3,
			std::chrono::seconds(1)
		);

        SendPacket(clientSocket, MessageType::Handshake, EncodeHandshake(protocolVer, nickname));

        std::optional<Packet> packet = RecvPacket(clientSocket);

        if (!packet)
        {
            throw HandshakeError("No server respond");
        }

        if (packet->type == MessageType::Reject)
        {   
            std::optional<ErrorNReject> errorNreject = DecodeReject(packet->content);

            if (!errorNreject)
            {
                throw HandshakeError("Malformed reject packet");
            }

            emit rejected(static_cast<int>(errorNreject->code), QString::fromStdString(errorNreject->rejection));

            throw HandshakeError(errorNreject->rejection);
        }

        if (packet->type != MessageType::Welcome)
        {
            throw HandshakeError("Wrong packet type");
        }

        std::optional<uint32_t> clientIDopt = DecodeUint32(packet->content);

        if (!clientIDopt)
        {
            throw HandshakeError("Malformed id packet");
        }

        clientId = *clientIDopt;
        qWarning() << "Connected as " << *clientIDopt;

		isConnected = true;
		emit connected();

        struct PendingFile
        {
            FileMessage info;
            std::string content;
        };
        
        std::unordered_map<uint32_t, PendingFile> pendingFile;

		while (true)
		{
			std::optional<Packet> message = RecvPacket(clientSocket);

			if (!message)
			{
				qWarning() << "Connection closed";
				break;
			}

            switch (message->type)
            {
            case MessageType::CTS: case MessageType::History:
            {
                std::optional<HistoryMessage> nickNtextNtime = DecodeHistory(message->content);

                if (!nickNtextNtime)
                {
                    qWarning() << "Malformed packet";
                    continue;
                }

                emit messageReceived(QString::fromStdString(nickNtextNtime->nick), QString::fromStdString(nickNtextNtime->text), static_cast<qint64>(nickNtextNtime->timestamp), message->type == MessageType::History);

                break;
            }

            case MessageType::FileBegin:
            {
                std::optional<FileMessage> file = DecodeFile(message->content);

                if (!file)
                {
                    qWarning() << "Malformed packet";
                    continue;
                }

                pendingFile.try_emplace(file->id, PendingFile{*file, {}});

                break;
            }

            case MessageType::FileChunk:
            {
                std::optional<ClientID> chunk = DecodeClientID(message->content);

                if (!chunk)
                {
                    qWarning() << "Malformed packet";
                    continue;
                }

                auto it = pendingFile.find(chunk->id);

                if (it == pendingFile.end())
                {
                    break;
                }

                PendingFile& pending = it->second;

                if (pending.info.size < pending.content.size() + chunk->other.size())
                {
                    pendingFile.erase(it);
                    break;
                }

                pending.content.append(chunk->other);

                if (pending.content.size() == pending.info.size)
                {
                    qWarning() << "File bytes received:" << chunk->id << pending.content.size();

                    switch (pending.info.type)
                    {
                    case MediaType::Photo:
                    {
                        std::optional<UrlNSize> urlNsize = makeImageUrl(QByteArray::fromStdString(pending.content));

                        if (!urlNsize)
                        {
                            pendingFile.erase(it);
                            qWarning() << "Invalid url";
                            continue;
                        }

                        emit imageReceived(QString::fromStdString(pending.info.nick), urlNsize->url, static_cast<qint64>(pending.info.timestamp), message->type == MessageType::History, urlNsize->size);
                        break;
                    }

                    case MediaType::Video:
                    {
                        std::optional<QUrl> videoUrl = cacheVideo(pending.content);

                        if (!videoUrl)
                        {
                            pendingFile.erase(it);
                            qWarning() << "Invalid url";
                            continue;
                        }

                        emit videoCached(QString::fromStdString(pending.info.nick), *videoUrl, static_cast<qint64>(pending.info.timestamp), message->type == MessageType::History);
                        break;
                    }
                    }

                    qWarning() << "File complete " << chunk->id << ' ' << pending.content.size();
                    pendingFile.erase(it);
                }

                break;
            }

            case MessageType::Handshake: case MessageType::Reject: case MessageType::STC:
            case MessageType::Welcome:
            {
                qWarning() << "Wrong message type";
                break;
            }

            default:
            {
                qWarning() << "Unknown message type";
                break;
            }
            }
		}
	}

	catch (const SocketError& e)
	{
		if (e.code() == ConnShutdown)
		{
			qWarning() << "Disconnected";
		}
		else if (e.code() == ECONNRESET)
		{
			qWarning() << "Peer disconnected";
		}
		else
		{
			qWarning() << e.what();
		}
	}

    catch (const HandshakeError& e)
    {
        qWarning() << QString::fromStdString(e.what());
    }

	catch (const std::exception& e)
	{
		qWarning() << "Error: " << e.what();
	}

	isConnected = false;
	emit disconnected();
}

std::optional<UrlNSize> ChatClient::makeImageUrl(const QByteArray& bytes)
{
    QBuffer buffer;
    buffer.setData(bytes);
    buffer.open(QIODeviceBase::ReadOnly);

    QImageReader reader(&buffer);

    QByteArray format(reader.format());

    if (format.isEmpty())
    {
        qWarning() << "Image format is null";
        return std::nullopt;
    }

    QSize size = reader.size();

    if (size.isNull())
    {
        qWarning() << "Size is null";
        return std::nullopt;
    }

    QImage image = reader.read();

    if (image.isNull())
    {
        qWarning() << "Failed to decode image: " << reader.errorString();
        return std::nullopt;
    }

    if (image.width() > 16384 || image.height() > 16384 ||
        image.width() <= 0 || image.height() <= 0)
    {
        qWarning() << "Image size is too big or invalid";
        return std::nullopt;
    }

    QString url(QString::fromLatin1("data:image/" + format + ";base64," + bytes.toBase64()));

    return UrlNSize{ url, size };
}

std::optional<QUrl> ChatClient::cacheVideo(std::string_view bytes)
{
    QDir dir;
    QString filePath = QStandardPaths::writableLocation(QStandardPaths::CacheLocation);

    if (!dir.mkpath(filePath))
    {
        qWarning() << "failed to create cache directoryl";
        return std::nullopt;
    }

    QByteArray data = QByteArray::fromRawData(bytes.data(), static_cast<qsizetype>(bytes.size()));
    QMimeDatabase database;
    QString suffix = database.mimeTypeForData(data).preferredSuffix();

    dir.setPath(filePath);

    QString fileID = QUuid::createUuid().toString();

    if (!suffix.isEmpty())
    {
        fileID += "." + suffix;
    }

    QString file = dir.filePath(fileID);

    QSaveFile fileFin(file);

    if (!fileFin.open(QIODevice::WriteOnly))
    {
        qWarning() << "failed to open file:" << fileFin.errorString();
        return std::nullopt;
    }

    qint64 written = fileFin.write(bytes.data(), bytes.size());

    if (written != bytes.size())
    {
        qWarning() << "wrong written size:" << fileFin.errorString();
        return std::nullopt;
    }

    if (!fileFin.commit())
    {
        qWarning() << "failed to commit:" << fileFin.errorString();
        return std::nullopt;
    }

    return QUrl::fromLocalFile(file);
}