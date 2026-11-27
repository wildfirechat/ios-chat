//
//  ContactSelectTableViewCell.h
//  WFChat UIKit
//
//  Created by WF Chat on 2017/10/25.
//  Copyright © 2017年 WildFireChat. All rights reserved.
//

#import <UIKit/UIKit.h>

@class WFCCUserInfo;

@interface WFCUContactSelectTableViewCell : UITableViewCell
@property(nonatomic, strong)NSString *friendUid;
/** 直接展示指定用户信息（用于组织架构机器人，不依赖好友关系） */
- (void)setUserInfo:(WFCCUserInfo *)userInfo;
@property(nonatomic, assign)BOOL multiSelect;
@property(nonatomic, assign)BOOL checked;
@property(nonatomic, assign)BOOL disabled;
@property(nonatomic, strong)UILabel *nameLabel;
@end
