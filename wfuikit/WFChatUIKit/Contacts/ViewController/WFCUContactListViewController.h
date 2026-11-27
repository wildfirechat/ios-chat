//
//  ContactListViewController.h
//  WFChat UIKit
//
//  Created by WF Chat on 2017/10/7.
//  Copyright © 2017年 WildFireChat. All rights reserved.
//

#import <UIKit/UIKit.h>
/** 组织架构机器人列表页：可从联系人、选人、发起聊天等入口进入 */
@interface WFCURobotListViewController : UIViewController
@property (nonatomic, assign)BOOL selectContact;
@property (nonatomic, assign)BOOL multiSelect;
@property (nonatomic, assign)int maxSelectCount;
@property (nonatomic, strong)NSArray *disableUsers;
@property (nonatomic, assign)BOOL disableUsersSelected;
@property (nonatomic, strong)void (^selectResult)(NSArray<NSString *> *contacts);
/** 多选时初始已选中的机器人ID（进入列表时展示勾选状态） */
@property (nonatomic, strong)NSArray<NSString *> *initialSelectedUserIds;
@end

@interface WFCUContactListViewController : UIViewController
@property (nonatomic, assign)BOOL selectContact;
@property (nonatomic, assign)BOOL multiSelect;
@property (nonatomic, assign)int maxSelectCount;//当多选时有效，0不限制。
@property (nonatomic, assign)BOOL withoutCheckBox;
@property (nonatomic, assign)BOOL isPushed;
@property (nonatomic, strong)void (^selectResult)(NSArray<NSString *> *contacts);
@property (nonatomic, strong)void (^cancelSelect)(void);
@property (nonatomic, strong)NSArray *disableUsers;
@property (nonatomic, assign)BOOL disableUsersSelected;
@property (nonatomic, strong)NSArray *candidateUsers;
@property (nonatomic, assign)BOOL showCreateChannel;
@property (nonatomic, strong)void (^createChannel)(void);
@property (nonatomic, assign)BOOL showMentionAll;
@property (nonatomic, strong)void (^mentionAll)(void);
@property (nonatomic, strong)NSString *groupId;
@end
